import { test } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { once } from 'node:events';
import { mkdtempSync,rmSync,rmdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { createAuthApi } from './auth-api.mjs';
import { createPostApi } from './post-api.mjs';
import { PostStore } from './post-store.mjs';
import { loadConfig } from './config.mjs';

const png=Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aTioAAAAASUVORK5CYII=','base64');
const wav=Buffer.alloc(44+1600);
wav.write('RIFF');wav.writeUInt32LE(wav.length-8,4);wav.write('WAVEfmt ',8);wav.writeUInt32LE(16,16);wav.writeUInt16LE(1,20);wav.writeUInt16LE(1,22);wav.writeUInt32LE(8000,24);wav.writeUInt32LE(16000,28);wav.writeUInt16LE(2,32);wav.writeUInt16LE(16,34);wav.write('data',36);wav.writeUInt32LE(1600,40);
const details={requestId:'postrequest00000001',shop:'Example Shop',title:'Fresh offers today',category:'Fashion',price:'499',details:'New collection',showPrice:true,showPeriod:true,startDate:'2026-10-29',endDate:'2026-11-05'};
async function fixture(t) {
  const folder=mkdtempSync(path.join(tmpdir(),'local-offers-post-test-')),file=path.join(folder,'auth.sqlite');
  const config=loadConfig({APP_ORIGIN:'http://127.0.0.1:5173',AUTH_DB_PATH:file});
  const auth=createAuthApi(config),posts=createPostApi(config,{session:auth.session});
  const server=http.createServer(async(req,res)=>{try {const url=new URL(req.url,config.origin);if(await posts.handle(req,res,url))return;await auth.handle(req,res,url);}catch{res.writeHead(500).end();}});
  server.listen(0,'127.0.0.1');await once(server,'listening');
  t.after(async()=>{await new Promise(resolve=>server.close(resolve));posts.close();auth.close();for(const suffix of ['','-wal','-shm'])rmSync(file+suffix,{force:true});rmdirSync(folder);});
  const base=`http://127.0.0.1:${server.address().port}`;
  return {base,file,headers:{Origin:config.origin,'X-Local-Offers':'1'},async login(role, phone=role==='owner'?'0000000001':'0000000002') {
    const response=await fetch(`${base}/local-offers/api/auth/phone`,{method:'POST',headers:{Origin:config.origin,'X-Local-Offers':'1','Content-Type':'application/json'},body:JSON.stringify({phone,password:'Test passphrase 42',role})});
    assert.equal(response.status,200);return {cookie:response.headers.getSetCookie()[0].split(';')[0],user:(await response.json()).user};
  }};
}
function form({post=details,photos=[png],music=wav,extra=false}={}) {
  const body=new FormData();body.append('post',JSON.stringify(post));
  for(const photo of photos)body.append('photos',new Blob([photo],{type:'image/png'}),'photo.png');
  if(music)body.append('music',new Blob([music],{type:'audio/wav'}),'song.wav');
  if(extra)body.append('evil','unexpected');return body;
}
const publish=(f,cookie,options={},headers={})=>fetch(`${f.base}/local-offers/api/posts`,{method:'POST',headers:{...f.headers,Cookie:cookie,...headers},body:form(options)});
test('only authenticated owners publish; customers and foreign origins are rejected',async t=>{
  const f=await fixture(t);assert.equal((await publish(f,'')).status,401);
  const customer=await f.login('customer');assert.equal((await publish(f,customer.cookie)).status,403);
  const owner=await f.login('owner');assert.equal((await publish(f,owner.cookie,{}, {Origin:'https://foreign.example'})).status,403);
  assert.deepEqual((await (await fetch(`${f.base}/local-offers/api/posts`)).json()).posts,[]);
});
test('published metadata, three photos and music persist in SQLite and appear to customers',async t=>{
  const f=await fixture(t),owner=await f.login('owner');
  const pricedDetails={...details,price:'699 to 999rs'};
  const response=await publish(f,owner.cookie,{post:pricedDetails,photos:[png,png,png]});assert.equal(response.status,201);
  const post=(await response.json()).post;assert.equal(post.images.length,3);assert.equal(post.music.clipSeconds,30);assert.equal(post.title,details.title);
  assert.equal(post.price,pricedDetails.price);
  const search = async query => (await fetch(`${f.base}/local-offers/api/shops/search?q=${encodeURIComponent(query)}`)).json();
  assert.deepEqual((await search('Made-up shop')).shops, []);
  const {shops} = await search('example');
  assert.equal(shops.length, 1);
  assert.equal(shops[0].name, details.shop);
  const profile = await (await fetch(`${f.base}/local-offers/api/shops/${shops[0].id}`)).json();
  assert.equal(profile.shop.posts[0].id, post.id);
  const duplicate=await publish(f,owner.cookie,{post:pricedDetails,photos:[png,png,png]});assert.equal((await duplicate.json()).post.id,post.id);
  const customer=await f.login('customer');
  const feed=await (await fetch(`${f.base}/local-offers/api/posts`,{headers:{Cookie:customer.cookie}})).json();assert.equal(feed.posts.length,1);assert.equal(feed.posts[0].id,post.id);
  assert.doesNotMatch(JSON.stringify(feed),/password|phone|google_sub|owner_id/);
  const shopPath=`${f.base}/local-offers/api/posts/${post.id}/shop`;
  const shopResponse=await fetch(shopPath);
  assert.equal(shopResponse.status,200);
  const {shop}=await shopResponse.json();
  assert.equal(shop.name,post.shop);
  assert.deepEqual(shop.posts.map(offer=>offer.id),[post.id]);
  assert.doesNotMatch(JSON.stringify(shop),/password|phone|google_sub|owner_id/);
  assert.equal(shop.postCount,1);
  assert.equal(shop.followers,0);
  const followHeaders={...f.headers,Cookie:customer.cookie};
  const signedFollow=await fetch(shopPath,{method:'PUT',headers:followHeaders});
  assert.equal(signedFollow.status,200);
  assert.equal((await signedFollow.json()).followers,1);
  const repeatFollow=await fetch(shopPath,{method:'PUT',headers:followHeaders});
  assert.equal((await repeatFollow.json()).followers,1);
  const customerApi = `${f.base}/local-offers/api/customer`;
  for (const kind of ['liked','saved','viewed']) {
    assert.equal((await fetch(`${customerApi}/posts/${post.id}/${kind}`,{method:'PUT',headers:followHeaders})).status,200);
  }
  const photoResponse = await fetch(`${customerApi}/photo`,{method:'PUT',headers:followHeaders,body:png});
  assert.equal(photoResponse.status,200);
  const activity = await (await fetch(`${customerApi}/profile`,{headers:followHeaders})).json();
  assert.deepEqual(['liked','saved','viewed'].map(kind=>activity[kind][0].id),[post.id,post.id,post.id]);
  assert.equal(activity.shops[0].name,post.shop);
  assert.equal((await fetch(f.base+activity.photoUrl,{headers:followHeaders})).status,200);
  const otherCustomer = await f.login('customer','0000000007');
  assert.equal((await fetch(f.base+activity.photoUrl,{headers:{Cookie:otherCustomer.cookie}})).status,404);
  assert.equal((await fetch(`${customerApi}/posts/${post.id}/liked`,{method:'DELETE',headers:followHeaders})).status,200);
  assert.deepEqual((await (await fetch(`${customerApi}/profile`,{headers:followHeaders})).json()).liked,[]);
  const personalized=await fetch(shopPath,{headers:{Cookie:customer.cookie}});
  assert.equal((await personalized.json()).shop.following,true);
  const unfollow=await fetch(shopPath,{method:'DELETE',headers:followHeaders});
  assert.equal((await unfollow.json()).followers,0);
  const ownShopPath=`${f.base}/local-offers/api/shops/me`;
  const fields={name:'Updated shop',category:'Retail',area:'Thoothukudi',description:'Local clothing and accessories.'};
  const saveProfile=cookie=>fetch(ownShopPath,{method:'PUT',headers:{...f.headers,Cookie:cookie,'Content-Type':'application/json'},body:JSON.stringify(fields)});
  assert.equal((await saveProfile(customer.cookie)).status,403);
  assert.equal((await saveProfile(owner.cookie)).status,200);
  const location = {latitude:8.8, longitude:78.1};
  const savePin = (cookie, profile) => fetch(ownShopPath,{method:'PUT',headers:{...f.headers,Cookie:cookie,'Content-Type':'application/json'},body:JSON.stringify(profile)});
  assert.equal((await savePin(owner.cookie,{...fields,location:{...location,latitude:91}})).status,400);
  assert.equal((await savePin(owner.cookie,{...fields,location})).status,200);
  const secondOwner = await f.login('owner','0000000003');
  assert.equal((await savePin(secondOwner.cookie,{...fields,name:'Closer shop',location:{latitude:8.81,longitude:78.1}})).status,200);
  const nearby = await (await fetch(`${f.base}/local-offers/api/shops/search?mode=nearby&lat=8.81&lng=78.1`)).json();
  assert.deepEqual(nearby.shops.map(shop=>shop.name),['Closer shop',fields.name]);
  assert.equal(nearby.shops[0].distanceKm,0);
  const farAway = await (await fetch(`${f.base}/local-offers/api/shops/search?mode=nearby&lat=10&lng=78.1`)).json();
  assert.deepEqual(farAway.shops,[]);
  const updated=(await (await fetch(shopPath)).json()).shop;
  for(const [key,value] of Object.entries(fields))assert.equal(updated[key],value);
  assert.equal(updated.posts[0].id,post.id);
  const upload=await fetch(ownShopPath,{method:'PUT',
    headers:{...f.headers,Cookie:owner.cookie,'Content-Type':'application/json'},
    body:JSON.stringify({...fields,avatar:png.toString('base64'),banner:png.toString('base64')})});
  assert.equal(upload.status,200);
  const withPhotos=(await (await fetch(shopPath)).json()).shop;
  assert.notEqual(withPhotos.avatarUrl,withPhotos.bannerUrl);
  const refreshedFeed = await (await fetch(`${f.base}/local-offers/api/posts`)).json();
  assert.equal(refreshedFeed.posts.find(item=>item.id===post.id).shopAvatarUrl,withPhotos.avatarUrl);
  for (const url of [withPhotos.avatarUrl,withPhotos.bannerUrl]) {
    assert.deepEqual(Buffer.from(await (await fetch(f.base+url)).arrayBuffer()),png);
  }
  assert.equal((await saveProfile(owner.cookie)).status,200);
  assert.equal((await (await fetch(shopPath)).json()).shop.bannerUrl,withPhotos.bannerUrl);
  const reopened=new PostStore(f.file);
  assert.equal(reopened.get(post.id).images.length,3);assert.equal(reopened.db.prepare('SELECT owner_id FROM posts WHERE id=?').get(post.id).owner_id,owner.user.id);
  assert.deepEqual(Buffer.from(reopened.media(post.images[0].split('/').pop()).bytes),png);reopened.close();
  const image=await fetch(f.base+post.images[0]);assert.equal(image.headers.get('content-type'),'image/png');assert.equal(image.headers.get('x-content-type-options'),'nosniff');assert.deepEqual(Buffer.from(await image.arrayBuffer()),png);
  const audio=await fetch(f.base+post.music.url,{headers:{Range:'bytes=0-43'}});assert.equal(audio.status,206);assert.equal((await audio.arrayBuffer()).byteLength,44);
  const invalid=await fetch(f.base+post.music.url,{headers:{Range:'bytes=99999-'}});assert.equal(invalid.status,416);
});
test('invalid metadata, disguised files, excessive photos and oversized images do not create posts',async t=>{
  const f=await fixture(t),owner=await f.login('owner');
  for(const options of [{post:{...details,title:''}},{post:{...details,endDate:'2026-01-01'}},{photos:[]},{photos:[png,png,png,png]},{photos:[Buffer.from('<script>alert(1)</script>')]},{extra:true}])assert.equal((await publish(f,owner.cookie,options)).status,400);
  const oversized=Buffer.concat([png,Buffer.alloc(5*1024*1024)]);assert.equal((await publish(f,owner.cookie,{photos:[oversized]})).status,413);
  assert.deepEqual((await (await fetch(`${f.base}/local-offers/api/posts`)).json()).posts,[]);
});

test('only the publishing owner can delete a post and its public media disappear', async t => {
  const f=await fixture(t);
  const owner=await f.login('owner');
  const other=await f.login('owner','0000000003');
  const customer=await f.login('customer');
  const {post}=await (await publish(f,owner.cookie)).json();
  const url=`${f.base}/local-offers/api/posts/${post.id}`;
  const remove=(cookie,headers={})=>fetch(url,{method:'DELETE',headers:{...f.headers,Cookie:cookie,...headers}});
  assert.equal(post.canDelete,true);
  assert.equal((await (await fetch(url,{headers:{Cookie:customer.cookie}})).json()).post.canDelete,false);
  assert.equal((await remove('')).status,401);
  assert.equal((await remove(customer.cookie)).status,403);
  assert.equal((await remove(other.cookie)).status,404);
  assert.equal((await remove(owner.cookie,{Origin:'https://example.test'})).status,403);
  assert.equal((await remove(owner.cookie)).status,200);
  assert.equal((await remove(owner.cookie)).status,200);
  assert.equal((await fetch(url)).status,404);
  assert.equal((await fetch(f.base+post.images[0])).status,404);
  const {shop}=await (await fetch(f.base+'/local-offers/api/shops/me',{headers:{Cookie:owner.cookie}})).json();
  assert.equal(shop.postCount,0);
});
