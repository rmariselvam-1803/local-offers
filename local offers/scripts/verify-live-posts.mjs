// Temporary synthetic account/post check. Never logs its password, phone, cookie or identity.
import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import { randomBytes,randomUUID } from 'node:crypto';
import { loadConfig } from '/opt/local-offers/current/server/config.mjs';
const config=loadConfig(),origin=config.origin,base=origin+'/local-offers/api';
const db=new DatabaseSync(config.database);db.exec('PRAGMA foreign_keys=ON');
let phone;
do {phone='000'+String(Math.floor(Math.random()*1e7)).padStart(7,'0');}while(db.prepare('SELECT 1 FROM phone_profiles WHERE phone=?').get(phone));
const password=randomBytes(24).toString('base64url'),requestId=randomUUID();
let cookie='',ownerId;
const assert=(ok,message)=>{if(!ok)throw new Error(message);};
async function login(role){
  const response=await fetch(base+'/auth/phone',{method:'POST',headers:{Origin:origin,'X-Local-Offers':'1','Content-Type':'application/json',Cookie:cookie},body:JSON.stringify({phone,password,role})});
  assert(response.status===200,'Synthetic account login failed');cookie=response.headers.getSetCookie().find(c=>c.startsWith('lo_session=')).split(';')[0];return (await response.json()).user;
}
const photo=readFileSync('/opt/local-offers/current/Mobile/build/web/assets/assets/images/add_photo_1.png');
const audio=readFileSync('/opt/local-offers/current/Mobile/build/web/assets/assets/audio/post-preview.wav');
function form(){
  const date=new Date().toISOString().slice(0,10),body=new FormData();
  body.append('post',JSON.stringify({requestId,shop:'API verification',title:'Temporary publishing test',category:'Test',price:'1',details:'Temporary verification record; removed automatically.',showPrice:true,showPeriod:true,startDate:date,endDate:date}));
  for(let i=0;i<3;i++)body.append('photos',new Blob([photo],{type:'image/png'}),'photo.png');
  body.append('music',new Blob([audio],{type:'audio/wav'}),'preview.wav');return body;
}
const publish=()=>fetch(base+'/posts',{method:'POST',headers:{Origin:origin,'X-Local-Offers':'1',Cookie:cookie},body:form()});
try {
  ownerId=(await login('owner')).id;
  const response=await publish();assert(response.status===201,'Owner publishing failed');
  const post=(await response.json()).post;assert(post.images.length===3&&post.music.clipSeconds===30,'Published media missing');
  assert((await (await publish()).json()).post.id===post.id,'Publish retry created a duplicate');
  assert(db.prepare('SELECT count(*) AS count FROM post_media WHERE post_id=?').get(post.id).count===4,'SQLite media storage failed');
  assert((await login('customer')).id===ownerId,'Synthetic identity unexpectedly changed');
  const feed=await (await fetch(base+'/posts',{headers:{Cookie:cookie}})).json();assert(feed.posts.some(row=>row.id===post.id),'Customer feed is missing the published post');
  const image=await fetch(origin+post.images[0]);assert(image.status===200&&Buffer.from(await image.arrayBuffer()).equals(photo),'Published photo did not survive storage');
  const music=await fetch(origin+post.music.url,{headers:{Range:'bytes=0-31'}});assert(music.status===206&&(await music.arrayBuffer()).byteLength===32,'Music range playback failed');
  assert((await publish()).status===403,'Customer was incorrectly allowed to publish');
  console.log(JSON.stringify({ownerPublish:true,sqlitePostAndFourMedia:true,customerFeed:true,photos:true,musicRange:true,idempotentRetry:true,customerPublishBlocked:true}));
} finally {
  if(ownerId){db.prepare('DELETE FROM posts WHERE owner_id=? AND request_id=?').run(ownerId,requestId);db.prepare('DELETE FROM users WHERE id=? AND google_sub=? AND EXISTS(SELECT 1 FROM phone_profiles WHERE user_id=? AND phone=?)').run(ownerId,`phone:${ownerId}`,ownerId,phone);}
  db.close();
}
