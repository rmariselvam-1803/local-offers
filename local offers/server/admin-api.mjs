import {randomUUID} from 'node:crypto';
import {AdminStore} from './admin-store.mjs';
import {PostStore} from './post-store.mjs';
import {readUpload} from './post-api.mjs';
const base='/local-offers/api/admin';
const fail=(status,message)=>Object.assign(new Error(message),{status});
const json=(res,status,data)=>{res.writeHead(status,{'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer'});res.end(JSON.stringify(data));};
function token(req){return (req.headers.cookie||'').split(';').map(s=>s.trim()).find(s=>s.startsWith('lo_admin='))?.slice(9);}
function cookie(value,config,seconds){return `lo_admin=${value}; Path=${base}; HttpOnly; SameSite=Strict; Max-Age=${seconds}${config.secure?'; Secure':''}`;}
async function body(req){if(!/^application\/json(?:;|$)/i.test(req.headers['content-type']||''))throw fail(415,'Send application/json.');let size=0;const chunks=[];for await(const c of req){size+=c.length;if(size>16384)throw fail(413,'Request is too large.');chunks.push(c);}let v;try{v=JSON.parse(Buffer.concat(chunks).toString());}catch{throw fail(400,'Invalid JSON.');}if(!v||typeof v!=='object'||Array.isArray(v))throw fail(400,'Invalid request.');return v;}
function validate(kind,value,partial=false){
 const spec=kind==='shops'?{name:100,area:100,category:80,status:20,ownerId:100}:kind==='offers'?{name:500,description:2000,end:10,status:20,shopId:100}:{name:100,area:100,status:20};
 if(Object.keys(value).some(k=>!Object.hasOwn(spec,k)))throw fail(400,'Unexpected field. Identity numbers and owner links cannot be changed here.');
 const out={};for(const [k,v] of Object.entries(value)){if(typeof v!=='string'||v.length>spec[k])throw fail(400,`Enter valid ${k}.`);out[k]=v.trim();if(['name','category','ownerId','shopId'].includes(k)&&!out[k])throw fail(400,`Enter ${k}.`);}
 if(partial&&'ownerId'in out)throw fail(400,'The shop owner identity cannot be changed.');
 if(!partial){for(const k of kind==='shops'?['name','area','category','status','ownerId']:['name'])if(!out[k]&&k!=='area')throw fail(400,`Enter ${k}.`);}
 const statuses=kind==='shops'?['Active','Pending','Inactive']:kind==='offers'?['Active','Expired']:['Active','Inactive'];if(out.status&&!statuses.includes(out.status))throw fail(400,'Invalid status.');
 if('status'in out&&!out.status)throw fail(400,'Select a status.');
 if('end'in out&&(!/^\d{4}-\d{2}-\d{2}$/.test(out.end)||Number.isNaN(Date.parse(out.end))||new Date(out.end).toISOString().slice(0,10)!==out.end))throw fail(400,'Enter a valid end date.');
 if(!Object.keys(out).length)throw fail(400,'Enter at least one change.');return out;
}
export function createAdminApi(config,{store=new AdminStore(config.database,{billingMode:config.razorpay?.keyId?.startsWith('rzp_test_')?'test':'live',billingConfigured:!!config.razorpay?.keyId&&!!config.razorpay?.keySecret}),posts=new PostStore(config.database)}={}){
 const rates=new Map();let hashes=0,uploads=0;
 function allowed(req){const key=req.socket.remoteAddress||'unknown',now=Date.now(),old=rates.get(key);if(!old||now-old.at>60000){if(rates.size>10000)rates.clear();rates.set(key,{at:now,count:1});return true;}return ++old.count<=20;}
 async function handle(req,res,url){
  if(url.pathname!==base&&!url.pathname.startsWith(base+'/'))return false;
  res.setHeader('Cache-Control','no-store');res.setHeader('X-Content-Type-Options','nosniff');
  try{
   if(!['GET','HEAD'].includes(req.method)&&(req.headers.origin!==config.origin||req.headers['x-local-offers']!=='1'))throw fail(403,'Request origin is not allowed.');
   const route=url.pathname.slice(base.length);
   if(route==='/login'&&req.method==='POST'){
    if(!allowed(req)||hashes>=2)throw fail(429,'Too many sign-in attempts. Please try again shortly.');
    const value=await body(req);if(typeof value.username!=='string'||!/^[a-zA-Z0-9._-]{3,60}$/.test(value.username)||typeof value.password!=='string'||value.password.length<8||value.password.length>128)throw fail(400,'Enter your administrator username and password.');
    hashes++;try{const result=await store.login(value.username,value.password);store.logout(token(req));res.setHeader('Set-Cookie',cookie(result.token,config,8*3600));json(res,200,{admin:result.admin});}finally{hashes--;}return true;
   }
   const admin=store.session(token(req));if(!admin)throw fail(401,'Administrator sign-in required.');
   if(route==='/me'&&req.method==='GET'){json(res,200,{admin});return true;}
   if(route==='/logout'&&req.method==='POST'){store.logout(token(req));res.setHeader('Set-Cookie',cookie('',config,0));json(res,200,{ok:true});return true;}
   const days=Number(url.searchParams.get('days')||30);if(![7,30,90].includes(days))throw fail(400,'Select 7, 30 or 90 days.');
   if(route==='/workspace'&&req.method==='GET'){
    const shops=store.shops(),offers=store.offers(),customers=store.customers();json(res,200,{admin,shops,offers,customers,owners:store.owners(),settings:store.preferences(admin),summary:store.summary(days),activity:store.activity(),limit:1000,truncated:[shops,offers,customers].some(rows=>rows.length===1000)});return true;
   }
   if((route==='/dashboard'||route==='/analytics')&&req.method==='GET'){json(res,200,{summary:store.summary(days),activity:store.activity(),tracking:{views:false,clicks:false,revenue:store.billingConfigured}});return true;}
   if(route==='/settings'){
    if(req.method==='GET'){json(res,200,{settings:store.preferences(admin)});return true;}
    if(req.method==='PATCH'){const v=await body(req);if(Object.keys(v).some(k=>!['name','email','city','alerts','digest'].includes(k))||typeof v.name!=='string'||!v.name.trim()||v.name.length>60||typeof v.city!=='string'||v.city.length>100||typeof v.email!=='string'||v.email.length>120||(v.email&&!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v.email))||typeof v.alerts!=='boolean'||typeof v.digest!=='boolean')throw fail(400,'Enter valid workspace preferences.');json(res,200,{settings:store.savePreferences(admin,{name:v.name.trim(),email:v.email.trim(),city:v.city.trim(),alerts:v.alerts,digest:v.digest})});return true;}
   }
   if(route==='/owners'&&req.method==='GET'){json(res,200,{owners:store.owners()});return true;}
   if(route==='/activity'&&req.method==='GET'){json(res,200,{activity:store.activity()});return true;}
   if(route==='/payments'&&req.method==='GET'){const limit=Number(url.searchParams.get('limit')||50),offset=Number(url.searchParams.get('offset')||0);if(!Number.isInteger(limit)||limit<1||limit>100||!Number.isInteger(offset)||offset<0)throw fail(400,'Use a limit of 1–100 and a non-negative offset.');json(res,200,{payments:store.payments(limit,offset),mode:store.billingMode,configured:store.billingConfigured});return true;}
   const media=route.match(/^\/media\/([a-f0-9-]{36})$/);
   if(media&&['GET','HEAD'].includes(req.method)){const file=store.db.prepare("SELECT mime,bytes FROM post_media WHERE id=? AND kind='photo'").get(media[1]);if(!file)throw fail(404,'Image not found.');res.writeHead(200,{'Content-Type':file.mime,'Content-Length':file.bytes.length,'Content-Security-Policy':"default-src 'none'; sandbox"});res.end(req.method==='HEAD'?undefined:Buffer.from(file.bytes));return true;}
   const match=route.match(/^\/(shops|offers|customers)(?:\/([a-zA-Z0-9_-]{16,100}))?(\/restore)?$/);
   if(match){const [,kind,id,restore]=match;
    if(!id&&req.method==='GET'){
     const archived=url.searchParams.get('archived');let rows=store[kind](archived==='1'||archived==='only',-1);if(archived==='only')rows=rows.filter(r=>r.archived);
     const shopId=url.searchParams.get('shopId');
     if(kind==='offers'&&shopId!==null)rows=rows.filter(offer=>offer.shopId===shopId);
     const q=(url.searchParams.get('q')||'').toLowerCase(),status=url.searchParams.get('status');if(q.length>100)throw fail(400,'Search is too long.');if(status&&status!=='All')rows=rows.filter(r=>r.status===status);if(q)rows=rows.filter(r=>`${r.name} ${r.area||''} ${r.phone||''} ${r.shop||''}`.toLowerCase().includes(q));const offset=Number(url.searchParams.get('offset')||0),limit=Number(url.searchParams.get('limit')||50);if(!Number.isInteger(offset)||offset<0||!Number.isInteger(limit)||limit<1||limit>100)throw fail(400,'Use a limit of 1–100 and a non-negative offset.');json(res,200,{items:rows.slice(offset,offset+limit),total:rows.length,limit,offset});return true;
    }
    if(!id&&kind==='shops'&&req.method==='POST'){const input=validate(kind,await body(req));const created=store.createShop(admin,input);json(res,201,{id:created});return true;}
    if(!id&&kind==='offers'&&req.method==='POST'){
     if(uploads>=2)throw fail(429,'Uploads are busy. Try again shortly.');uploads++;
     try{const upload=await readUpload(req);const shop=store.shops().find(s=>s.id===url.searchParams.get('shopId'));if(!shop||shop.status!=='Active')throw fail(400,'Select an active shop.');const p={...upload.data,shop:shop.name,category:shop.category};const post=posts.create(shop.ownerId,p,upload.files);store.audit(admin,'create','offers',post.id);json(res,201,{id:post.id});}finally{uploads--;}return true;
    }
    if(id&&restore&&req.method==='POST'){store.archive(admin,kind,id,true);json(res,200,{ok:true});return true;}
    if(id&&!restore&&req.method==='GET'){const record=store[kind](true,-1).find(r=>r.id===id);if(!record)throw fail(404,'Record not found.');json(res,200,{item:record});return true;}
    if(id&&!restore&&req.method==='PATCH'){store.update(admin,kind,id,validate(kind,await body(req),true));json(res,200,{ok:true});return true;}
    if(id&&!restore&&req.method==='DELETE'){store.archive(admin,kind,id);json(res,200,{ok:true,archived:true});return true;}
   }
   throw fail(404,'Administrator endpoint not found.');
  }catch(error){json(res,error.status||500,{error:error.status?error.message:'The administrator request could not be completed.'});req.resume();return true;}
 }
 return {handle,close(){store.close();posts.close();}};
}
