import { test } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import { once } from 'node:events';
import { AuthStore } from './auth-store.mjs';
import { createAuthApi } from './auth-api.mjs';
import { loadConfig } from './config.mjs';
import { mkdtempSync, rmSync, rmdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';

async function fixture(t, { secure = false } = {}) {
  const config = loadConfig({ APP_ORIGIN:secure ? 'https://freshlyfish.starlosoft.com' : 'http://127.0.0.1:5173', AUTH_DB_PATH:':memory:' });
  let nonce = '', valid = true, verified = true;
  const api = createAuthApi(config, { verify:async token => {
    if (token !== 'valid-token') throw new Error('invalid_signature');
    return { sub:'google-user-1', name:'Test User', email:'test@example.com', email_verified:verified, nonce:valid ? nonce : 'wrong-nonce' };
  } });
  const server = http.createServer(async (req,res) => { await api.handle(req,res,new URL(req.url,config.origin)); });
  server.listen(0,'127.0.0.1'); await once(server,'listening');
  t.after(async () => { await new Promise(resolve => server.close(resolve)); api.close(); });
  const base = `http://127.0.0.1:${server.address().port}/local-offers`;
  return {
    config, base,
    set valid(value) { valid = value; }, set verified(value) { verified = value; },
    async start(role = 'customer') {
      const response = await fetch(`${base}/auth/google?role=${role}&requestId=abcdefghijklmnop`);
      const html = await response.text();
      nonce = html.match(/<script nonce="([^"]+)"/)[1];
      return { response, html, cookie:response.headers.getSetCookie()[0].split(';')[0] };
    },
    complete(cookie, credential = 'valid-token', origin = config.origin) {
      return fetch(`${base}/auth/google/complete`,{method:'POST',headers:{Origin:origin,'X-Local-Offers':'1','Content-Type':'application/json',Cookie:cookie},body:JSON.stringify({credential})});
    },
  };
}

test('anonymous access is rejected and invalid roles cannot start authentication', async t => {
  const f = await fixture(t);
  assert.equal((await fetch(`${f.base}/api/auth/me`)).status,401);
  assert.equal((await fetch(`${f.base}/auth/google?role=admin&requestId=abcdefghijklmnop`)).status,400);
});

test('Google identity creates an opaque HttpOnly session with server-bound role and logout revokes it', async t => {
  const f = await fixture(t);
  const start = await f.start('owner');
  assert.match(start.html,/nonce:/);
  assert.match(start.response.headers.get('content-security-policy'),/frame-ancestors 'none'/);
  assert.equal(start.response.headers.get('referrer-policy'),'strict-origin-when-cross-origin');
  const response = await f.complete(start.cookie);
  assert.equal(response.status,200);
  const cookies = response.headers.getSetCookie();
  const sessionCookie = cookies.find(c => c.startsWith('lo_session='));
  assert.match(sessionCookie,/HttpOnly; SameSite=Lax/);
  assert.doesNotMatch(sessionCookie,/valid-token|test@example/);
  const data = await response.json();
  assert.equal(data.role,'owner');
  assert.equal(data.user.email,'test@example.com');
  assert.equal(data.token,undefined);
  const cookie = sessionCookie.split(';')[0];
  const me = await fetch(`${f.base}/api/auth/me`,{headers:{Cookie:cookie}});
  assert.deepEqual(await me.json(),data);
  assert.equal((await f.complete(start.cookie)).status,401);
  const logout = await fetch(`${f.base}/api/auth/logout`,{method:'POST',headers:{Origin:f.config.origin,'X-Local-Offers':'1',Cookie:cookie}});
  assert.equal(logout.status,200);
  assert.equal((await fetch(`${f.base}/api/auth/me`,{headers:{Cookie:cookie}})).status,401);
});

test('forged token, wrong nonce, unverified email, missing challenge and foreign origin are rejected', async t => {
  const f = await fixture(t);
  assert.equal((await f.complete('')).status,401);
  let start = await f.start();
  assert.equal((await f.complete(start.cookie,'forged')).status,401);
  start = await f.start(); f.valid = false;
  assert.equal((await f.complete(start.cookie)).status,401);
  f.valid = true; f.verified = false; start = await f.start();
  assert.equal((await f.complete(start.cookie)).status,401);
  f.verified = true; start = await f.start();
  assert.equal((await f.complete(start.cookie,'valid-token','https://attacker.example')).status,403);
  assert.equal((await f.complete(start.cookie)).status,200);
});

test('production session cookies are Secure and invalid public HTTP config fails closed', async t => {
  assert.throws(() => loadConfig({APP_ORIGIN:'http://example.com'}),/HTTPS/);
  const f = await fixture(t,{secure:true});
  const start = await f.start();
  const response = await f.complete(start.cookie);
  assert.match(response.headers.getSetCookie().find(c => c.startsWith('lo_session=')),/; Secure/);
});

test('users are keyed by Google subject and expired credentials cannot be reused', () => {
  const store = new AuthStore(':memory:');
  try {
    const profile = {sub:'stable-sub',email:'first@example.com',name:'Name'};
    const first = store.createSession(profile,'customer',10);
    const second = store.createSession({...profile,email:'updated@example.com'},'owner',10);
    assert.equal(first.user.id,second.user.id);
    assert.equal(store.session(first.token).user.email,'updated@example.com');
    store.clean(Date.now() + 11000);
    assert.equal(store.session(first.token),null);
    const challenge = store.challenge('owner','abcdefghijklmnop');
    store.clean(Date.now() + 301000);
    assert.equal(store.consumeChallenge(challenge.token),null);
  } finally { store.close(); }
});

function phoneRequest(f, phone, role = 'customer', cookie = '', password = 'Test passphrase 42') {
  return fetch(`${f.base}/api/auth/phone`, {method:'POST', headers:{Origin:f.config.origin,
    'X-Local-Offers':'1','Content-Type':'application/json',Cookie:cookie},
    body:JSON.stringify({phone,password,role,phoneVerified:true,userId:'someone-elses-id'})});
}
test('phone entry validates exactly ten ASCII digits, rejects foreign origins, and saves an unverified session', async t => {
  const f = await fixture(t,{secure:true});
  for (const phone of ['123','12345678901','123456789x','12345 6789',1234567890,null,'１２３４５６７８９０']) {
    assert.equal((await phoneRequest(f,phone)).status,400);
  }
  assert.equal((await phoneRequest(f,'0123456789','admin')).status,400);
  assert.equal((await fetch(`${f.base}/api/auth/phone`,{method:'POST',headers:{Origin:'https://foreign.example','X-Local-Offers':'1','Content-Type':'application/json'},body:JSON.stringify({phone:'0123456789',role:'customer'})})).status,403);
  const response = await phoneRequest(f,'0123456789','owner');
  assert.equal(response.status,200);
  const data = await response.json();
  assert.equal(data.role,'owner');
  assert.equal(data.user.phone,'0123456789');
  assert.equal(data.user.phoneVerified,false);
  assert.equal(data.user.provider,'phone');
  assert.equal(data.user.passwordSet,true);
  assert.equal(data.user.password,undefined);
  assert.equal(data.user.password_hash,undefined);
  assert.notEqual(data.user.id,'someone-elses-id');
  const setCookie = response.headers.getSetCookie()[0];
  assert.match(setCookie,/HttpOnly; SameSite=Lax.*Secure/);
  assert.doesNotMatch(setCookie,/0123456789/);
  const cookie = setCookie.split(';')[0];
  assert.deepEqual(await (await fetch(`${f.base}/api/auth/me`,{headers:{Cookie:cookie}})).json(),data);
  assert.equal((await fetch(`${f.base}/api/auth/logout`,{method:'POST',headers:{Origin:f.config.origin,'X-Local-Offers':'1',Cookie:cookie}})).status,200);
  assert.equal((await fetch(`${f.base}/api/auth/me`,{headers:{Cookie:cookie}})).status,401);
});
test('same mobile and password reopen the same account after logout or from another browser', async t => {
  const f = await fixture(t);
  const first = await phoneRequest(f,'9999999999');
  const firstData = await first.json(), firstCookie = first.headers.getSetCookie()[0].split(';')[0];
  const wrong = await phoneRequest(f,'9999999999','customer','','Wrong passphrase 42');
  assert.equal(wrong.status,401);
  assert.equal(wrong.headers.getSetCookie().length,0);
  const returning = await phoneRequest(f,'9999999999');
  assert.equal((await returning.json()).user.id,firstData.user.id);
  const resumed = await phoneRequest(f,'9999999999','owner',firstCookie);
  assert.equal((await resumed.json()).user.id,firstData.user.id);
  assert.equal((await fetch(`${f.base}/api/auth/me`,{headers:{Cookie:firstCookie}})).status,401);
  const googleStart = await f.start();
  const google = await f.complete(googleStart.cookie);
  const googleData = await google.json(), googleCookie = google.headers.getSetCookie().find(c=>c.startsWith('lo_session=')).split(';')[0];
  const phoneAfterGoogle = await phoneRequest(f,'9999999999','customer',googleCookie);
  assert.notEqual((await phoneAfterGoogle.json()).user.id,googleData.user.id);
  const logoutCookie=resumed.headers.getSetCookie()[0].split(';')[0];
  await fetch(`${f.base}/api/auth/logout`,{method:'POST',headers:{Origin:f.config.origin,'X-Local-Offers':'1',Cookie:logoutCookie}});
  assert.equal((await (await phoneRequest(f,'9999999999')).json()).user.id,firstData.user.id);
});
test('SQLite stores only salted password hashes and keeps one phone account with Google identities separate', async () => {
  const store = new AuthStore(':memory:');
  try {
    const google = store.createSession({sub:'google-stable',email:'person@example.com'},'customer',60);
    const phone = await store.createPhoneSession('0123456789','Test passphrase 42','owner',60);
    assert.deepEqual({...store.db.prepare('SELECT phone,verified FROM phone_profiles WHERE user_id=?').get(phone.user.id)}, {phone:'0123456789',verified:0});
    assert.equal(store.session(google.token).user.email,'person@example.com');
    assert.equal(store.session(phone.token).user.phone,'0123456789');
    const account=store.db.prepare('SELECT password_hash FROM phone_accounts WHERE phone=?').get('0123456789');
    assert.match(account.password_hash,/^scrypt\$32768\$8\$3\$/);
    assert.doesNotMatch(account.password_hash,/Test passphrase/);
    const second=await store.createPhoneSession('0123456789','Test passphrase 42','customer',60);
    assert.equal(second.user.id,phone.user.id);
    assert.equal(store.db.prepare('SELECT count(*) AS count FROM phone_accounts').get().count,1);
    const different=await store.createPhoneSession('1234567890','Test passphrase 42','customer',60);
    assert.notEqual(store.db.prepare('SELECT password_hash FROM phone_accounts WHERE user_id=?').get(different.user.id).password_hash,account.password_hash);
  } finally { store.close(); }
});
test('missing passwords are rejected and repeated wrong passwords temporarily lock the phone account', async t => {
  const f=await fixture(t);
  for(const password of ['',null,'short','x'.repeat(129)]) assert.equal((await phoneRequest(f,'8888888888','customer','',password)).status,400);
  assert.equal((await phoneRequest(f,'8888888888')).status,200);
  for(let i=0;i<5;i++) assert.equal((await phoneRequest(f,'8888888888','customer','','Wrong passphrase 42')).status,401);
  assert.equal((await phoneRequest(f,'8888888888')).status,429);
});
test('concurrent signups cannot duplicate a mobile account', async t => {
  const f=await fixture(t);
  const results=await Promise.all([phoneRequest(f,'7777777777'),phoneRequest(f,'7777777777')]);
  assert.deepEqual(results.map(r=>r.status).sort(),[200,409]);
  const created=await results.find(r=>r.status===200).json();
  assert.equal((await (await phoneRequest(f,'7777777777')).json()).user.id,created.user.id);
});
test('legacy duplicate phone profiles retain the oldest identity across restart; first password needs its owned session', async () => {
  const folder=mkdtempSync(path.join(tmpdir(),'local-offers-auth-test-'));
  const file=path.join(folder,'auth.sqlite');
  let store=new AuthStore(file);
  try {
    const old=store.createSession({sub:'phone:legacy-first',email:'',name:'Original account'},'customer',60);
    const later=store.createSession({sub:'phone:legacy-later',email:'',name:'Later duplicate'},'customer',60);
    store.db.prepare('UPDATE users SET created_at=1 WHERE id=?').run(old.user.id);
    store.db.prepare('UPDATE users SET created_at=2 WHERE id=?').run(later.user.id);
    for(const user of [old.user,later.user])store.db.prepare('INSERT INTO phone_profiles(user_id,phone) VALUES (?,?)').run(user.id,'6666666666');
    store.close(); store=new AuthStore(file);
    assert.equal(store.session(old.token).user.passwordSet,false);
    await assert.rejects(store.createPhoneSession('6666666666','Test passphrase 42','customer',60),{status:409});
    await assert.rejects(store.createPhoneSession('6666666666','Test passphrase 42','customer',60,later.token),{status:409});
    const secured=await store.createPhoneSession('6666666666','Test passphrase 42','customer',60,old.token);
    assert.equal(secured.user.id,old.user.id);
    assert.equal(secured.user.passwordSet,true);
    assert.equal(store.session(old.token),null);
    store.close(); store=new AuthStore(file);
    assert.equal((await store.createPhoneSession('6666666666','Test passphrase 42','owner',60)).user.id,old.user.id);
    assert.equal(store.db.prepare('SELECT count(*) AS count FROM phone_profiles').get().count,2);
  } finally {
    store.close();
    for(const suffix of ['','-wal','-shm'])rmSync(file+suffix,{force:true});
    rmdirSync(folder);
  }
});
