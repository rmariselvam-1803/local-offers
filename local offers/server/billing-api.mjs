import {BillingStore,billingError} from './billing-store.mjs';
import {RazorpayGateway,signatureMatches} from './razorpay.mjs';
const base='/local-offers/api/billing';
const json=(res,status,data)=>{res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});res.end(JSON.stringify(data));};
async function raw(req,max=16384){let size=0;const chunks=[];for await(const chunk of req){size+=chunk.length;if(size>max)throw billingError(413,'Request is too large.');chunks.push(chunk);}return Buffer.concat(chunks);}
async function body(req){if(!/^application\/json(?:;|$)/i.test(req.headers['content-type']||''))throw billingError(415,'Send application/json.');try{return JSON.parse((await raw(req)).toString());}catch(e){if(e.status)throw e;throw billingError(400,'Invalid request.');}}
export function createBillingApi(config,{session,store=new BillingStore(config.database),gateway=new RazorpayGateway(config.razorpay)}={}){
 const cfg=config.razorpay||{},ready=!!cfg.keyId&&!!cfg.keySecret,mode=cfg.keyId?.startsWith('rzp_live_')?'live':'test',working=new Set(),rates=new Map();let concurrent=0,timer=null,polling=false;
 const account=req=>{const s=session(req);if(!s)throw billingError(401,'Sign in to manage your subscription.');if(s.user.provider==='phone'&&!s.user.passwordSet)throw billingError(403,'Set an account password before subscribing.');return s;};
 const limited=id=>{const now=Date.now(),r=rates.get(id);if(!r||now-r.at>60000){if(rates.size>10000)rates.clear();rates.set(id,{at:now,n:1});return;}if(++r.n>20)throw billingError(429,'Too many payment checks. Try again shortly.');};
 async function reconcile(order){if(!order?.provider_id)return [];const results=await gateway.payments(order.provider_id);for(const p of results.items||[])if(p.order_id===order.provider_id&&(p.status==='captured'||p.status==='refunded'))store.settle(order,p);return results.items||[];}
 const state=s=>({...store.status(s.user.id,s.role,mode),configured:ready,history:store.history(s.user.id,s.role,mode)});
 async function handle(req,res,url){if(url.pathname!==base&&!url.pathname.startsWith(base+'/'))return false;
  try{
   const route=url.pathname.slice(base.length);
   if(route==='/webhook'&&req.method==='POST'){
    if(!ready||!cfg.webhookSecret)throw billingError(503,'Webhook is not configured.');const bytes=await raw(req,262144);if(!signatureMatches(bytes,req.headers['x-razorpay-signature'],cfg.webhookSecret))throw billingError(400,'Invalid webhook signature.');let event;try{event=JSON.parse(bytes);}catch{throw billingError(400,'Invalid webhook body.');}
    const eventId=req.headers['x-razorpay-event-id'];if(typeof eventId!=='string'||eventId.length>150)throw billingError(400,'Missing event ID.');if(store.db.prepare('SELECT 1 FROM billing_webhooks WHERE id=?').get(eventId)){json(res,200,{ok:true});return true;}
    if(['payment.captured','order.paid','refund.processed'].includes(event.event)){const payment=event.payload?.payment?.entity;const refund=event.payload?.refund?.entity;const id=payment?.id||refund?.payment_id;if(id&&/^pay_[a-zA-Z0-9]+$/.test(id)){const actual=await gateway.payment(id),order=store.byProvider(actual.order_id);if(order&&order.mode===mode&&order.key_id===cfg.keyId)store.settle(order,actual);}}
    store.db.prepare('INSERT OR IGNORE INTO billing_webhooks VALUES (?,?)').run(eventId,Date.now());json(res,200,{ok:true});return true;
   }
   if(!['GET','HEAD'].includes(req.method)&&(req.headers.origin!==config.origin||req.headers['x-local-offers']!=='1'))throw billingError(403,'Request origin is not allowed.');
   const s=account(req);limited(s.user.id);const key=`${s.user.id}:${s.role}:${mode}`;
   if(route==='/status'&&req.method==='GET'){json(res,200,state(s));return true;}
   if(route==='/trial'&&req.method==='POST'){store.startTrial(s.user.id,s.role,mode);json(res,200,state(s));return true;}
   if(!ready)throw billingError(503,'Razorpay checkout is not configured yet.');
   if(working.has(key)||concurrent>=4)throw billingError(429,'A payment request is already running. Please wait.');working.add(key);concurrent++;
   try{
    if(route==='/orders'&&req.method==='POST'){
     let order=store.pending(s.user.id,s.role,mode);if(order?.provider_id){const found=await reconcile(order);order=store.get(order.id);if(order.status==='paid'){json(res,200,{...state(s),alreadyPaid:true});return true;}if(found.some(p=>p.status==='authorized'&&p.order_id===order.provider_id))throw billingError(409,'Payment is authorized and awaiting capture. Use Check payment; do not pay again.');}
     order=store.reserve(s.user.id,s.role,mode,cfg.keyId);if(order.key_id!==cfg.keyId)throw billingError(409,'An existing payment uses another gateway key. Contact support.');
     if(!order.provider_id){const existing=await gateway.find(order.id);order=store.attach(order,existing||await gateway.create(order));}
     json(res,200,{id:order.id,orderId:order.provider_id,keyId:cfg.keyId,amount:order.amount,currency:'INR',mode,name:'Local Offer Shop',description:state(s).plan,prefill:{name:s.user.name,email:s.user.email||'',contact:s.user.phone||''}});return true;
    }
    if((route==='/verify'||route==='/check')&&req.method==='POST'){
     const input=await body(req);if(!input||typeof input.id!=='string')throw billingError(400,'Select a valid payment.');const order=store.get(input.id);if(!order||order.user_id!==s.user.id||order.role!==s.role||order.mode!==mode)throw billingError(404,'Payment order not found.');if(order.key_id!==cfg.keyId)throw billingError(409,'This payment uses another gateway key. Contact support.');
     if(route==='/verify'){if(input.orderId!==order.provider_id||!/^pay_[a-zA-Z0-9]+$/.test(input.paymentId||'')||!signatureMatches(order.provider_id+'|'+input.paymentId,input.signature,cfg.keySecret))throw billingError(400,'Payment signature verification failed.');const payment=await gateway.payment(input.paymentId);store.settle(order,payment);}else{if(!order.provider_id){const existing=await gateway.find(order.id);if(existing)store.attach(order,existing);}await reconcile(store.get(order.id));}
     json(res,200,state(s));return true;
    }
    throw billingError(404,'Billing endpoint not found.');
   }finally{working.delete(key);concurrent--;}
  }catch(e){json(res,e.status||500,{error:e.status?e.message:'Could not complete the payment request.'});req.resume();return true;}
 }
 async function reconcileBatch(){if(!ready||polling)return;polling=true;try{const rows=store.db.prepare("SELECT * FROM billing_orders WHERE mode=? AND key_id=? AND (status IN ('creating','pending') OR (status='paid' AND ends_at>?)) AND last_checked_at<? ORDER BY last_checked_at,created_at LIMIT 10").all(mode,cfg.keyId,Date.now(),Date.now()-60000);for(let order of rows){const key=`${order.user_id}:${order.role}:${mode}`;if(working.has(key)||concurrent>=4)continue;working.add(key);concurrent++;try{store.db.prepare('UPDATE billing_orders SET last_checked_at=? WHERE id=?').run(Date.now(),order.id);if(!order.provider_id){const found=await gateway.find(order.id);if(found)order=store.attach(order,found);}await reconcile(order);}catch{/* Retry next cycle; never log gateway payloads or credentials. */}finally{working.delete(key);concurrent--;}}}finally{polling=false;}}
 return {handle,canPublish:user=>ready&&store.status(user,'owner',mode).active,reconcileBatch,startReconciliation(){if(!timer){timer=setInterval(()=>{void reconcileBatch();},60000);timer.unref();}},close(){if(timer)clearInterval(timer);store.close();}};
}
