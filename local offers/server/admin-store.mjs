import {DatabaseSync} from 'node:sqlite';
import {createHash,randomBytes,randomUUID} from 'node:crypto';
import {hashPassword,verifyPassword} from './password.mjs';
import {managementSchema,visiblePost} from './admin-schema.mjs';
const digest=v=>createHash('sha256').update(v).digest('hex');
const fail=(status,message)=>Object.assign(new Error(message),{status});
export class AdminStore {
 constructor(file,{billingMode='live',billingConfigured=false}={}){this.billingMode=billingMode;this.billingConfigured=billingConfigured;this.db=new DatabaseSync(file);this.db.exec('PRAGMA foreign_keys=ON; PRAGMA journal_mode=WAL; PRAGMA busy_timeout=5000');managementSchema(this.db);this.sync();}
 sync(){
  this.db.exec(`INSERT OR IGNORE INTO user_roles SELECT user_id,role FROM sessions;
    INSERT OR IGNORE INTO user_roles SELECT owner_id,'owner' FROM posts;`);
  const owners=this.db.prepare(`SELECT p.* FROM posts p WHERE NOT EXISTS (SELECT 1 FROM managed_shops s WHERE s.owner_id=p.owner_id)
    AND p.id=(SELECT p2.id FROM posts p2 WHERE p2.owner_id=p.owner_id ORDER BY p2.created_at DESC,p2.id DESC LIMIT 1)`).all();
  const insert=this.db.prepare('INSERT OR IGNORE INTO managed_shops(id,owner_id,name,category,created_at) VALUES (?,?,?,?,?)');
  for(const p of owners)insert.run(randomUUID(),p.owner_id,p.shop_name,p.category,p.created_at);
 }
 async bootstrap(username,password){
  if(this.db.prepare('SELECT 1 FROM administrators LIMIT 1').get())throw fail(409,'An administrator already exists. No credential was changed.');
  if(!/^[a-zA-Z0-9._-]{3,60}$/.test(username)||typeof password!=='string'||password.length<12||password.length>128)throw fail(400,'Use a valid username and a password with 12–128 characters.');
  const hash=await hashPassword(password);
  // Recheck after async hashing to avoid concurrent bootstrap accounts.
  this.db.exec('BEGIN IMMEDIATE');
  try{if(this.db.prepare('SELECT 1 FROM administrators LIMIT 1').get())throw fail(409,'An administrator already exists.');this.db.prepare('INSERT INTO administrators(id,username,password_hash,created_at) VALUES (?,?,?,?)').run(randomUUID(),username,hash,Date.now());this.db.exec('COMMIT');}catch(e){this.db.exec('ROLLBACK');throw e;}
 }
 async login(username,password){
  const admin=this.db.prepare('SELECT * FROM administrators WHERE username=?').get(username);
  if(admin?.locked_until>Date.now())throw fail(429,'Too many incorrect passwords. Try again in 15 minutes.');
  // Do the same expensive comparison for unknown names to avoid a fast username oracle.
  this.dummyHash ||= await hashPassword(randomBytes(24).toString('base64url'));
  if(!await verifyPassword(password,admin?.password_hash||this.dummyHash)||!admin){
   if(admin)this.db.prepare('UPDATE administrators SET failed_attempts=failed_attempts+1,locked_until=CASE WHEN failed_attempts+1>=5 THEN ? ELSE 0 END WHERE id=?').run(Date.now()+900000,admin.id);
   throw fail(401,'Username or password is incorrect.');
  }
  if(this.db.prepare('SELECT locked_until FROM administrators WHERE id=?').get(admin.id).locked_until>Date.now())throw fail(429,'Too many incorrect passwords. Try again in 15 minutes.');
  this.db.prepare('UPDATE administrators SET failed_attempts=0,locked_until=0 WHERE id=?').run(admin.id);
  this.db.prepare('DELETE FROM admin_sessions WHERE expires_at<=?').run(Date.now());
  const token=randomBytes(32).toString('base64url');
  this.db.prepare('INSERT INTO admin_sessions VALUES (?,?,?)').run(digest(token),admin.id,Date.now()+8*3600000);
  return {token,admin:{id:admin.id,username:admin.username}};
 }
 session(token){if(typeof token!=='string'||token.length>128)return null;return this.db.prepare('SELECT a.id,a.username FROM admin_sessions s JOIN administrators a ON a.id=s.admin_id WHERE s.token_hash=? AND s.expires_at>?').get(digest(token),Date.now())||null;}
 logout(token){if(typeof token==='string'&&token.length<=128)this.db.prepare('DELETE FROM admin_sessions WHERE token_hash=?').run(digest(token));}
 audit(admin,action,entity,id){this.db.prepare('INSERT INTO admin_audit(admin_id,action,entity,entity_id,created_at) VALUES (?,?,?,?,?)').run(admin.id,action,entity,id,Date.now());}
 transaction(fn){this.db.exec('BEGIN IMMEDIATE');try{const v=fn();this.db.exec('COMMIT');return v;}catch(e){this.db.exec('ROLLBACK');throw e;}}
 shops(includeArchived=false,limit=1000){this.sync();return this.db.prepare(`SELECT s.*,u.name AS owner_name,u.email,
   (SELECT m.id FROM posts p JOIN post_media m ON m.post_id=p.id AND m.kind='photo' WHERE p.owner_id=s.owner_id ORDER BY p.created_at DESC,m.position LIMIT 1) AS photo,
   (SELECT count(*) FROM posts p LEFT JOIN post_controls c ON c.post_id=p.id WHERE p.owner_id=s.owner_id AND c.deleted_at IS NULL) AS offers
   FROM managed_shops s JOIN users u ON u.id=s.owner_id ${includeArchived?'':'WHERE s.deleted_at IS NULL'} ORDER BY s.created_at DESC LIMIT ?`).all(limit).map(r=>({id:r.id,ownerId:r.owner_id,name:r.name,area:r.area,category:r.category,status:r.status,ownerName:r.owner_name,email:r.email,offers:r.offers,imageUrl:r.photo?`/local-offers/api/admin/media/${r.photo}`:null,createdAt:r.created_at,archived:!!r.deleted_at}));}
 offers(includeArchived=false,limit=1000){this.sync();return this.db.prepare(`SELECT p.*,s.id AS shop_id,s.name AS managed_name,c.status AS moderation_status,c.deleted_at,
   (SELECT id FROM post_media m WHERE m.post_id=p.id AND m.kind='photo' ORDER BY position,id LIMIT 1) AS photo
   FROM posts p JOIN managed_shops s ON s.owner_id=p.owner_id LEFT JOIN post_controls c ON c.post_id=p.id
   ${includeArchived?'':'WHERE c.deleted_at IS NULL AND s.deleted_at IS NULL'} ORDER BY p.created_at DESC,p.id DESC LIMIT ?`).all(limit).map(r=>({id:r.id,name:r.title,shopId:r.shop_id,shop:r.managed_name,category:r.category,price:r.price,description:r.details,start:r.start_date,end:r.end_date,status:r.moderation_status||'Active',views:null,clicks:null,imageUrl:r.photo?`/local-offers/api/admin/media/${r.photo}`:null,createdAt:r.created_at,archived:!!r.deleted_at}));}
 customers(includeArchived=false,limit=1000){this.sync();return this.db.prepare(`SELECT u.id,u.name,u.email,u.created_at,p.phone,coalesce(c.status,'Active') AS status,coalesce(c.area,'') AS area,c.deleted_at
   FROM users u LEFT JOIN phone_profiles p ON p.user_id=u.id LEFT JOIN account_controls c ON c.user_id=u.id
   WHERE EXISTS (SELECT 1 FROM user_roles r WHERE r.user_id=u.id AND r.role='customer') ${includeArchived?'':'AND c.deleted_at IS NULL'} ORDER BY u.created_at DESC LIMIT ?`).all(limit).map(r=>({id:r.id,name:r.name,email:r.email,phone:r.phone||'',area:r.area,status:r.status,joined:new Date(r.created_at).toISOString().slice(0,10),createdAt:r.created_at,archived:!!r.deleted_at,tone:''}));}
 owners(){this.sync();return this.db.prepare(`SELECT u.id,u.name,u.email,p.phone FROM users u LEFT JOIN phone_profiles p ON p.user_id=u.id WHERE EXISTS (SELECT 1 FROM user_roles r WHERE r.user_id=u.id AND r.role='owner') AND NOT EXISTS (SELECT 1 FROM account_controls c WHERE c.user_id=u.id AND (c.status!='Active' OR c.deleted_at IS NOT NULL)) ORDER BY u.name LIMIT 1000`).all();}
 preferences(admin){const v=this.db.prepare('SELECT value FROM admin_preferences WHERE admin_id=?').get(admin.id);return v?JSON.parse(v.value):{name:'Local Offer Shop',email:'',city:'',alerts:true,digest:false};}
 savePreferences(admin,value){return this.transaction(()=>{this.db.prepare('INSERT INTO admin_preferences VALUES (?,?) ON CONFLICT(admin_id) DO UPDATE SET value=excluded.value').run(admin.id,JSON.stringify(value));this.audit(admin,'update','settings',admin.id);return value;});}
 createShop(admin,input){this.sync();const owner=this.owners().find(u=>u.id===input.ownerId);if(!owner)throw fail(400,'Select an existing active shop owner. The owner must sign in to the app first.');if(this.db.prepare('SELECT 1 FROM managed_shops WHERE owner_id=?').get(input.ownerId))throw fail(409,'That owner already has a shop. Edit or restore the existing shop.');return this.transaction(()=>{const id=randomUUID();this.db.prepare('INSERT INTO managed_shops(id,owner_id,name,area,category,status,created_at) VALUES (?,?,?,?,?,?,?)').run(id,input.ownerId,input.name,input.area,input.category,input.status,Date.now());this.audit(admin,'create','shops',id);return id;});}
 update(admin,kind,id,input){
  return this.transaction(()=>{
   if(kind==='shops'){
    const old=this.db.prepare('SELECT * FROM managed_shops WHERE id=?').get(id);if(!old)throw fail(404,'Shop not found.');
    this.db.prepare('UPDATE managed_shops SET name=?,area=?,category=?,status=? WHERE id=?').run(input.name??old.name,input.area??old.area,input.category??old.category,input.status??old.status,id);
    if(input.name)this.db.prepare('UPDATE posts SET shop_name=? WHERE owner_id=?').run(input.name,old.owner_id);
   }else if(kind==='offers'){
    const old=this.db.prepare('SELECT * FROM posts WHERE id=?').get(id);if(!old)throw fail(404,'Offer not found.');
    if(input.shopId){const s=this.db.prepare('SELECT * FROM managed_shops WHERE id=? AND deleted_at IS NULL').get(input.shopId);if(!s||s.owner_id!==old.owner_id)throw fail(400,'An offer cannot be moved to a different owner.');}
    const end=input.end??old.end_date;if(end<old.start_date)throw fail(400,'End date must be on or after the start date.');
    this.db.prepare('UPDATE posts SET title=?,details=?,end_date=? WHERE id=?').run(input.name??old.title,input.description??old.details,end,id);
    if(input.status)this.db.prepare('INSERT INTO post_controls(post_id,status) VALUES (?,?) ON CONFLICT(post_id) DO UPDATE SET status=excluded.status').run(id,input.status);
   }else{
    const old=this.db.prepare("SELECT 1 FROM user_roles WHERE user_id=? AND role='customer'").get(id);if(!old)throw fail(404,'Customer not found.');
    if(input.name)this.db.prepare('UPDATE users SET name=?,updated_at=? WHERE id=?').run(input.name,Date.now(),id);
    this.db.prepare("INSERT INTO account_controls(user_id,area,status) VALUES (?,?,?) ON CONFLICT(user_id) DO UPDATE SET area=coalesce(?,area),status=coalesce(?,status)").run(id,input.area||'',input.status||'Active',input.area??null,input.status??null);
    if(input.status==='Inactive')this.db.prepare('DELETE FROM sessions WHERE user_id=?').run(id);
   }
   this.audit(admin,'update',kind,id);
  });
 }
 archive(admin,kind,id,restore=false){return this.transaction(()=>{
  const [table,key]=kind==='shops'?['managed_shops','id']:kind==='offers'?['post_controls','post_id']:['account_controls','user_id'];
  const exists=kind==='shops'?this.db.prepare('SELECT 1 FROM managed_shops WHERE id=?').get(id):kind==='offers'?this.db.prepare('SELECT 1 FROM posts WHERE id=?').get(id):this.db.prepare("SELECT 1 FROM user_roles WHERE user_id=? AND role='customer'").get(id);
  if(!exists)throw fail(404,'Record not found.');
  if(kind!=='shops')this.db.prepare(`INSERT OR IGNORE INTO ${table}(${key}) VALUES (?)`).run(id);
  this.db.prepare(`UPDATE ${table} SET deleted_at=? WHERE ${key}=?`).run(restore?null:Date.now(),id);
  if(kind==='customers'&&!restore)this.db.prepare('DELETE FROM sessions WHERE user_id=?').run(id);
  this.audit(admin,restore?'restore':'archive',kind,id);
 });}
 summary(days=30){this.sync();const count=sql=>this.db.prepare(sql).get().n;const since=Date.now()-days*86400000;
  return {shops:count('SELECT count(*) AS n FROM managed_shops WHERE deleted_at IS NULL'),offers:count('SELECT count(*) AS n FROM posts p LEFT JOIN post_controls c ON c.post_id=p.id JOIN managed_shops s ON s.owner_id=p.owner_id WHERE c.deleted_at IS NULL AND s.deleted_at IS NULL'),customers:count("SELECT count(*) AS n FROM user_roles r LEFT JOIN account_controls c ON c.user_id=r.user_id WHERE r.role='customer' AND c.deleted_at IS NULL"),pending:count("SELECT count(*) AS n FROM managed_shops WHERE status='Pending' AND deleted_at IS NULL"),activeOffers:count(`SELECT count(*) AS n FROM posts p WHERE ${visiblePost}`),activeSessions:this.db.prepare('SELECT count(*) AS n FROM sessions WHERE expires_at>?').get(Date.now()).n,
    newCustomers:this.db.prepare("SELECT count(*) AS n FROM users u JOIN user_roles r ON r.user_id=u.id WHERE r.role='customer' AND u.created_at>=?").get(since).n,
    newOffers:this.db.prepare('SELECT count(*) AS n FROM posts WHERE created_at>=?').get(since).n,views:null,clicks:null,revenue:this.billingConfigured?this.db.prepare("SELECT coalesce(sum(amount),0)/100.0 AS revenue FROM billing_orders WHERE mode=? AND status='paid'").get(this.billingMode).revenue:null,billingMode:this.billingMode,days,
    daily:this.db.prepare("SELECT strftime('%Y-%m-%d',created_at/1000,'unixepoch') AS day,count(*) AS offers FROM posts WHERE created_at>=? GROUP BY day ORDER BY day").all(since),
    customerDaily:this.db.prepare("SELECT strftime('%Y-%m-%d',u.created_at/1000,'unixepoch') AS day,count(*) AS count FROM users u JOIN user_roles r ON r.user_id=u.id AND r.role='customer' WHERE u.created_at>=? GROUP BY day ORDER BY day").all(since),
    shopDaily:this.db.prepare("SELECT strftime('%Y-%m-%d',created_at/1000,'unixepoch') AS day,count(*) AS count FROM managed_shops WHERE created_at>=? GROUP BY day ORDER BY day").all(since),
    categories:this.db.prepare("SELECT category,count(*) AS count FROM posts p LEFT JOIN post_controls c ON c.post_id=p.id WHERE c.deleted_at IS NULL GROUP BY category ORDER BY count(*) DESC").all()};
 }
 activity(){return this.db.prepare('SELECT a.action,a.entity,a.entity_id AS entityId,a.created_at AS createdAt,u.username FROM admin_audit a JOIN administrators u ON u.id=a.admin_id ORDER BY a.id DESC LIMIT 50').all();}
 payments(limit=50,offset=0){if(!this.db.prepare("SELECT 1 FROM sqlite_master WHERE name='billing_orders'").get())return [];return this.db.prepare('SELECT b.id,b.role,b.mode,b.amount,b.currency,b.status,b.provider_id AS orderId,b.payment_id AS paymentId,b.created_at AS createdAt,b.starts_at AS startsAt,b.ends_at AS expiresAt,u.name,u.email FROM billing_orders b JOIN users u ON u.id=b.user_id WHERE b.mode=? ORDER BY b.created_at DESC LIMIT ? OFFSET ?').all(this.billingMode,limit,offset);}
 close(){this.db.close();}
}

