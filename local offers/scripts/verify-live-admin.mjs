// Run on the VPS. Never emit administrator credentials, cookies or account details.
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const origin='https://freshlyfish.starlosoft.com',base='/local-offers/api/admin';
const text=readFileSync('/var/lib/local-offers/.admin-credentials.local','utf8');
const username=/^Username: (.+)$/m.exec(text)?.[1],password=/^Password: (.+)$/m.exec(text)?.[1];
if(!username||!password)throw Error('Administrator credential file is not configured.');
let cookie;
const request=(route,options={})=>fetch(origin+base+route,{...options,headers:{Origin:origin,'X-Local-Offers':'1','Content-Type':'application/json',...(cookie?{Cookie:cookie}:{}),...options.headers},signal:AbortSignal.timeout(20000)});
try{
 const anonymous=await request('/workspace');assert.equal(anonymous.status,401);
 const login=await request('/login',{method:'POST',body:JSON.stringify({username,password})});assert.equal(login.status,200);
 const raw=login.headers.get('set-cookie');assert.ok(raw.includes('Secure')&&raw.includes('HttpOnly')&&raw.includes('SameSite=Strict'));cookie=raw.split(';')[0];
 assert.equal((await request('/me')).status,200);
 const workspace=await request('/workspace');assert.equal(workspace.status,200);const data=await workspace.json();
 assert.ok(Array.isArray(data.shops)&&Array.isArray(data.offers)&&Array.isArray(data.customers));assert.equal(data.summary.views,null);assert.ok(data.summary.revenue===null||data.summary.revenue>=0);
 const denied=await request('/settings',{method:'PATCH',headers:{Origin:'https://foreign.example'},body:JSON.stringify({})});assert.equal(denied.status,403);
 assert.equal((await request('/analytics?days=7')).status,200);
 assert.equal((await request('/offers?limit=10')).status,200);
 assert.equal((await request('/logout',{method:'POST'})).status,200);
 assert.equal((await request('/me')).status,401);cookie=undefined;
 console.log(JSON.stringify({adminLogin:true,secureCookie:true,separateAdminAuthorization:true,realWorkspace:true,foreignOriginBlocked:true,analytics:true,logoutRevoked:true,shops:data.summary.shops,offers:data.summary.offers,customers:data.summary.customers}));
}finally{if(cookie)await request('/logout',{method:'POST'}).catch(()=>{});}
