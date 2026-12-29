import { OAuth2Client } from 'google-auth-library';
import { AuthStore } from './auth-store.mjs';
import { googlePage } from './google-page.mjs';
import { validPassword } from './password.mjs';

const base = '/local-offers';
function cookies(req) {
  return Object.fromEntries((req.headers.cookie || '').split(';').map(s => s.trim().split('=')).filter(p => p.length === 2));
}
function json(res, status, data) {
  res.writeHead(status, { 'Content-Type':'application/json; charset=utf-8', 'Cache-Control':'no-store', 'X-Content-Type-Options':'nosniff' });
  res.end(JSON.stringify(data));
}
function cookie(name, token, config, seconds, path = `${base}/`) {
  return `${name}=${token}; Path=${path}; HttpOnly; SameSite=Lax; Max-Age=${seconds}${config.secure ? '; Secure' : ''}`;
}
async function readJson(req) {
  let text = '';
  for await (const chunk of req) {
    text += chunk;
    if (Buffer.byteLength(text) > 16000) throw new Error('too_large');
  }
  return JSON.parse(text);
}

export function createAuthApi(config, { store = new AuthStore(config.database), verify } = {}) {
  const google = new OAuth2Client(config.googleClientId);
  const verifyToken = verify || (async credential => {
    const ticket = await google.verifyIdToken({ idToken:credential, audience:config.googleClientId });
    return ticket.getPayload();
  });
  const rates = new Map();
  function allowed(req) {
    const key = req.socket.remoteAddress || 'unknown';
    const now = Date.now(), entry = rates.get(key);
    if (!entry || now - entry.start > 60000) {
      if (rates.size > 10000) rates.clear();
      rates.set(key, { start:now, count:1 }); return true;
    }
    return ++entry.count <= 30;
  }
  async function handle(req, res, url) {
    if (!url.pathname.startsWith(`${base}/auth/`) && !url.pathname.startsWith(`${base}/api/`)) return false;
    res.setHeader('Cache-Control','no-store');
    res.setHeader('Referrer-Policy','no-referrer');
    const method = req.method;
    if (!['GET','HEAD'].includes(method) && (req.headers.origin !== config.origin || req.headers['x-local-offers'] !== '1')) {
      json(res,403,{error:'Request origin is not allowed.'}); return true;
    }
    if (url.pathname === `${base}/api/health` && method === 'GET') {
      json(res,200,{ok:true,googleEnabled:!!config.googleClientId}); return true;
    }
    if (url.pathname === `${base}/api/auth/me` && method === 'GET') {
      const session = store.session(cookies(req).lo_session);
      json(res,session ? 200 : 401, session || {error:'Not signed in.'}); return true;
    }
    if (url.pathname === `${base}/api/auth/logout` && method === 'POST') {
      store.logout(cookies(req).lo_session);
      res.setHeader('Set-Cookie',cookie('lo_session','',config,0));
      json(res,200,{ok:true}); return true;
    }
    if (url.pathname === `${base}/api/auth/phone` && method === 'POST') {
      if (!allowed(req)) { json(res,429,{error:'Too many attempts. Try again in a minute.'}); return true; }
      let body;
      try { body = await readJson(req); } catch { json(res,400,{error:'Enter a valid 10-digit mobile number.'}); return true; }
      if (!body || typeof body.phone !== 'string' || !/^\d{10}$/.test(body.phone) || !['customer','owner'].includes(body.role)) {
        json(res,400,{error:'Enter exactly 10 digits and select a valid account type.'}); return true;
      }
      if (!validPassword(body.password)) { json(res,400,{error:'Use a password with 8 to 128 characters.'}); return true; }
      const oldToken = cookies(req).lo_session;
      let session;
      try { session = await store.createPhoneSession(body.phone,body.password,body.role,config.sessionSeconds,oldToken); }
      catch(error) { json(res,[400,401,403,409,429].includes(error.status) ? error.status : 500,{error:error.status ? error.message : 'Could not sign in. Please try again.'}); return true; }
      store.logout(oldToken);
      res.setHeader('Set-Cookie',cookie('lo_session',session.token,config,config.sessionSeconds));
      json(res,200,{user:session.user,role:session.role}); return true;
    }
    if (url.pathname === `${base}/auth/google` && method === 'GET') {
      if (!allowed(req)) { json(res,429,{error:'Too many sign-in attempts. Try again in a minute.'}); return true; }
      const role = url.searchParams.get('role'), requestId = url.searchParams.get('requestId') || '';
      if (!['customer','owner'].includes(role) || !/^[a-zA-Z0-9_-]{16,100}$/.test(requestId)) { json(res,400,{error:'Invalid sign-in request.'}); return true; }
      if (!config.googleClientId) { json(res,503,{error:'Google Sign-In is not configured.'}); return true; }
      const challenge = store.challenge(role,requestId);
      // GIS validates its embedding origin from the cross-origin resource request.
      // Send only our public origin to Google, never the login URL/query string.
      res.setHeader('Referrer-Policy','strict-origin-when-cross-origin');
      res.setHeader('Set-Cookie',cookie('lo_login',challenge.token,config,300,`${base}/auth/`));
      res.setHeader('Content-Security-Policy', `default-src 'none'; script-src 'nonce-${challenge.nonce}' https://accounts.google.com/gsi/client; style-src 'unsafe-inline' https://accounts.google.com; frame-src https://accounts.google.com; connect-src 'self' https://accounts.google.com; img-src https://*.googleusercontent.com https://accounts.google.com data:; base-uri 'none'; frame-ancestors 'none'`);
      res.writeHead(200,{'Content-Type':'text/html; charset=utf-8'});
      res.end(googlePage({clientId:config.googleClientId,nonce:challenge.nonce,origin:config.origin,role,requestId})); return true;
    }
    if (url.pathname === `${base}/auth/google/complete` && method === 'POST') {
      if (!allowed(req)) { json(res,429,{error:'Too many sign-in attempts.'}); return true; }
      const challenge = store.consumeChallenge(cookies(req).lo_login);
      res.setHeader('Set-Cookie',cookie('lo_login','',config,0,`${base}/auth/`));
      if (!challenge) { json(res,401,{error:'Sign-in expired. Close this window and try again.'}); return true; }
      let body;
      try { body = await readJson(req); } catch (_) { json(res,400,{error:'Invalid sign-in response.'}); return true; }
      if (typeof body.credential !== 'string' || body.credential.length > 15000) { json(res,400,{error:'Google credential is required.'}); return true; }
      try {
        const profile = await verifyToken(body.credential);
        // The official library verifies signature, audience, issuer and expiry. Nonce binds it to this browser's login.
        if (!profile || profile.nonce !== challenge.nonce || !profile.sub || !profile.email || profile.email_verified !== true) throw new Error('invalid_identity');
        const session = store.createSession(profile,challenge.role,config.sessionSeconds);
        store.logout(cookies(req).lo_session);
        res.setHeader('Set-Cookie',[cookie('lo_login','',config,0,`${base}/auth/`),cookie('lo_session',session.token,config,config.sessionSeconds)]);
        json(res,200,{user:session.user,role:session.role});
      } catch (_) { json(res,401,{error:'Google identity verification failed. Close this window and sign in again.'}); }
      return true;
    }
    json(res,404,{error:'API endpoint not found.'}); return true;
  }
  return { handle, session:req => store.session(cookies(req).lo_session), close:() => store.close() };
}
