import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const origin='https://freshlyfish.starlosoft.com';
const credentials=readFileSync(new URL('../.admin-freshlyfish-credentials.local',import.meta.url),'utf8');
const username=/^Username: (.+)$/m.exec(credentials)?.[1],password=/^Password: (.+)$/m.exec(credentials)?.[1];
if(!username||!password)throw Error('Live administrator credentials are unavailable.');
let cookie;
const request=(route,options={})=>fetch(origin+'/local-offers/'+route,{...options,headers:{Origin:origin,'X-Local-Offers':'1','Content-Type':'application/json',...(cookie?{Cookie:cookie}:{}),...options.headers},signal:AbortSignal.timeout(20000)});
try{
 const config=await request('api/push/config');assert.equal(config.status,200);const publicConfig=await config.json();assert.equal(typeof publicConfig.configured,'boolean');assert.ok(!JSON.stringify(publicConfig).includes('private_key'));
 assert.equal((await request('api/admin/push')).status,401);
 const login=await request('api/admin/login',{method:'POST',body:JSON.stringify({username,password})});assert.equal(login.status,200);cookie=login.headers.get('set-cookie').split(';')[0];
 const response=await request('api/admin/push');assert.equal(response.status,200);const stats=await response.json();assert.ok(Array.isArray(stats.devices)&&Array.isArray(stats.history));
 const foreign=await request('api/admin/push',{method:'POST',headers:{Origin:'https://foreign.example'},body:'{}'});assert.equal(foreign.status,403);
 for(const asset of ['push.js','app_sw.js?v=4','admin/'])assert.equal((await request(asset)).status,200);
 const js=await(await request('admin/admin-app.js')).text();assert.ok(js.includes('async function pushPage()'));
 console.log(JSON.stringify({pushApi:true,configured:stats.configured,adminProtected:true,adminPage:true,scopedWorker:true,foreignOriginBlocked:true,registeredDevices:stats.devices.reduce((sum,d)=>sum+d.count,0),notificationsSentDuringCheck:0}));
}finally{if(cookie)await request('api/admin/logout',{method:'POST'}).catch(()=>{});}
