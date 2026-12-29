import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {GoogleAuth} from 'google-auth-library';
import {randomUUID} from 'node:crypto';
import {AdminStore} from './admin-store.mjs';
import {visiblePost} from './admin-schema.mjs';
import {pushSchema} from './push-schema.mjs';
const base='/local-offers/api/push', adminBase='/local-offers/api/admin/push';
const reply=(res,status,data)=>{res.writeHead(status,{'Content-Type':'application/json','Cache-Control':'no-store'});res.end(JSON.stringify(data));};
export function createPushApi(config,{session,send,adminStore=new AdminStore(config.database)}={}) {
  const db=new DatabaseSync(config.database);
  pushSchema(db);
  db.exec(`CREATE TABLE IF NOT EXISTS push_inbox_reads (
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role TEXT NOT NULL, notification_id TEXT NOT NULL,
    PRIMARY KEY(user_id, role, notification_id)
  )`);
  db.exec(`PRAGMA foreign_keys=ON; CREATE TABLE IF NOT EXISTS push_devices(token TEXT PRIMARY KEY,user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,role TEXT NOT NULL,updated_at INTEGER NOT NULL); CREATE TABLE IF NOT EXISTS push_deliveries(id TEXT PRIMARY KEY,title TEXT NOT NULL,body TEXT NOT NULL,audience TEXT NOT NULL,created_at INTEGER NOT NULL,sent INTEGER NOT NULL,failed INTEGER NOT NULL);`);
  const cfg=config.firebase||{};
  const ready=!!(cfg.web?.appId&&cfg.web?.projectId&&cfg.vapidKey&&cfg.credentialsPath);
  let auth,busy=false,timer;
  function inbox(account) {
    return db.prepare(`
      WITH items AS (
        SELECT 'offer:' || p.id AS id, p.id AS postId, p.shop_name AS title,
          p.title AS body, p.created_at AS createdAt
        FROM posts p WHERE ? = 'customer' AND p.owner_id != ? AND ${visiblePost}
        UNION ALL
        SELECT 'admin:' || id, NULL, title, body, created_at
        FROM push_deliveries WHERE audience IN ('all', ?)
      )
      SELECT items.*, r.notification_id IS NOT NULL AS isRead
      FROM items LEFT JOIN push_inbox_reads r
        ON r.notification_id = items.id AND r.user_id = ? AND r.role = ?
      ORDER BY createdAt DESC, items.id DESC LIMIT 50
    `).all(account.role, account.user.id, account.role, account.user.id, account.role);
  }
  async function deliver(token,title,body){
    if(send)return send(token,title,body);
    if(!auth){const credentials=JSON.parse(readFileSync(cfg.credentialsPath,'utf8'));if(credentials.project_id!==cfg.web.projectId)throw Error('project_mismatch');auth=new GoogleAuth({credentials,scopes:['https://www.googleapis.com/auth/firebase.messaging']});}
    const client=await auth.getClient();
    await client.request({url:`https://fcm.googleapis.com/v1/projects/${encodeURIComponent(cfg.web.projectId)}/messages:send`,method:'POST',data:{message:{token,data:{title,body,url:'/local-offers/'},webpush:{headers:{TTL:'3600'}}}},timeout:15000});
  }
  async function handle(req,res,url){
    const isAdmin=url.pathname===adminBase;
    const isInbox=url.pathname===base+'/inbox';
    if(!isAdmin&&!isInbox&&url.pathname!==base+'/config'&&url.pathname!==base+'/device')return false;
    try{
      if(!['GET','POST','DELETE'].includes(req.method)){reply(res,405,{error:'Method not allowed.'});return true;}
      if(req.method!=='GET'&&(req.headers.origin!==config.origin||req.headers['x-local-offers']!=='1')){reply(res,403,{error:'Request origin is not allowed.'});return true;}
      if(url.pathname===base+'/config'&&req.method==='GET'){reply(res,200,{configured:ready,...(ready?{firebase:cfg.web,vapidKey:cfg.vapidKey}:{})});return true;}
      const account=isAdmin?adminStore.session((req.headers.cookie||'').split(';').map(s=>s.trim()).find(s=>s.startsWith('lo_admin='))?.slice(9)):session(req);
      if(!account){reply(res,401,{error:'Sign in required.'});return true;}
      if(isInbox&&req.method==='GET'){reply(res,200,{items:inbox(account)});return true;}
      if(isAdmin&&req.method==='GET'){reply(res,200,{configured:ready,devices:db.prepare('SELECT role,count(*) AS count FROM push_devices GROUP BY role').all(),history:db.prepare('SELECT * FROM push_deliveries ORDER BY created_at DESC LIMIT 30').all()});return true;}
      let bytes=0,chunks=[];for await(const chunk of req){bytes+=chunk.length;if(bytes>8192){reply(res,413,{error:'Request too large.'});return true;}chunks.push(chunk);}
      let value;try{value=JSON.parse(Buffer.concat(chunks).toString());}catch{reply(res,400,{error:'Invalid request.'});return true;}
      if(!value||typeof value!=='object'||Array.isArray(value)){reply(res,400,{error:'Invalid request.'});return true;}
      if(isInbox){
        if(req.method!=='POST'||!Array.isArray(value.ids)||value.ids.length>50){
          reply(res,400,{error:'Invalid notification selection.'});return true;
        }
        const selected=new Set(value.ids);
        const mark=db.prepare('INSERT OR IGNORE INTO push_inbox_reads VALUES(?,?,?)');
        for(const item of inbox(account)){
          if(selected.has(item.id))mark.run(account.user.id,account.role,item.id);
        }
        reply(res,200,{ok:true});return true;
      }
      if(!isAdmin){
        if(typeof value.token!=='string'||value.token.length<20||value.token.length>4096||/\s/.test(value.token)){reply(res,400,{error:'Invalid device token.'});return true;}
        if(req.method==='DELETE')db.prepare('DELETE FROM push_devices WHERE token=? AND user_id=?').run(value.token,account.user.id);
        else if(req.method==='POST'){
          if(!ready){reply(res,503,{error:'Notifications are awaiting Firebase configuration.'});return true;}
          if(db.prepare('SELECT user_id FROM push_devices WHERE token=?').get(value.token)?.user_id!==account.user.id)db.prepare('DELETE FROM push_offer_queue WHERE token=?').run(value.token);
          db.prepare('DELETE FROM push_devices WHERE user_id=? AND token NOT IN (SELECT token FROM push_devices WHERE user_id=? ORDER BY updated_at DESC LIMIT 9)').run(account.user.id,account.user.id);
          db.prepare('INSERT INTO push_devices VALUES(?,?,?,?) ON CONFLICT(token) DO UPDATE SET user_id=excluded.user_id,role=excluded.role,updated_at=excluded.updated_at').run(value.token,account.user.id,account.role,Date.now());
        }else{reply(res,405,{error:'Method not allowed.'});return true;}
        reply(res,200,{ok:true});return true;
      }
      if(req.method!=='POST'){reply(res,405,{error:'Method not allowed.'});return true;}
      if(!ready){reply(res,503,{error:'Firebase configuration is required.'});return true;}
      if(typeof value.title!=='string'||!value.title.trim()||value.title.length>100||typeof value.body!=='string'||!value.body.trim()||value.body.length>500||!['all','customer','owner'].includes(value.audience)){reply(res,400,{error:'Enter a title, message and valid audience.'});return true;}
      if(busy){reply(res,429,{error:'A notification is already being sent.'});return true;}
      busy=true;let sent=0,failed=0;
      try{
        const devices=db.prepare("SELECT token FROM push_devices WHERE updated_at>? AND (?='all' OR role=?) AND user_id IN (SELECT id FROM users EXCEPT SELECT user_id FROM account_controls WHERE status!='Active' OR deleted_at IS NOT NULL)").all(Date.now()-90*86400000,value.audience,value.audience);
        for(const device of devices){try{await deliver(device.token,value.title.trim(),value.body.trim());sent++;}catch(error){failed++;if(['UNREGISTERED'].includes(error.response?.data?.error?.details?.find(d=>d.errorCode)?.errorCode))db.prepare('DELETE FROM push_devices WHERE token=?').run(device.token);}}
        db.prepare('INSERT INTO push_deliveries VALUES(?,?,?,?,?,?,?)').run(randomUUID(),value.title.trim(),value.body.trim(),value.audience,Date.now(),sent,failed);
        reply(res,200,{sent,failed});
      }finally{busy=false;}
      return true;
    }catch{if(!res.headersSent)reply(res,500,{error:'Notification request failed. Check Firebase configuration.'});return true;}
  }
  async function processOffers(){
    if(!ready||busy)return;busy=true;
    try{
      const rows=db.prepare(`SELECT q.post_id,q.token,p.shop_name,p.title FROM push_offer_queue q JOIN posts p ON p.id=q.post_id JOIN push_devices d ON d.token=q.token WHERE q.sent_at IS NULL AND q.attempts<3 AND d.role='customer' AND d.updated_at>? AND NOT EXISTS(SELECT 1 FROM account_controls c WHERE c.user_id=d.user_id AND (c.status!='Active' OR c.deleted_at IS NOT NULL)) AND ${visiblePost} ORDER BY p.created_at LIMIT 20`).all(Date.now()-90*86400000);
      for(const row of rows){db.prepare('UPDATE push_offer_queue SET attempts=attempts+1 WHERE post_id=? AND token=?').run(row.post_id,row.token);try{await deliver(row.token,row.shop_name,row.title);db.prepare('UPDATE push_offer_queue SET sent_at=? WHERE post_id=? AND token=?').run(Date.now(),row.post_id,row.token);}catch(error){if(error.response?.data?.error?.details?.some(d=>d.errorCode==='UNREGISTERED'))db.prepare('DELETE FROM push_devices WHERE token=?').run(row.token);}}
    }finally{busy=false;}
  }
  return {handle,processOffers,start(){if(!timer){timer=setInterval(()=>{processOffers().catch(()=>{});},60000);timer.unref();}},close(){clearInterval(timer);db.close();adminStore.close();}};
}
