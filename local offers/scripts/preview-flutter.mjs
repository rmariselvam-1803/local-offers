import http from 'node:http';
import { createReadStream, existsSync } from 'node:fs';
import { stat } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { loadConfig } from '../server/config.mjs';
import { createAuthApi } from '../server/auth-api.mjs';
import { createPostApi } from '../server/post-api.mjs';
import { createAdminApi } from '../server/admin-api.mjs';
import { createBillingApi } from '../server/billing-api.mjs';
import { createPushApi } from '../server/push-api.mjs';

const root = fileURLToPath(new URL('../Mobile/build/web/', import.meta.url));
const config = loadConfig();
const port = config.port;
const auth = createAuthApi(config);
const billing=createBillingApi(config,{session:auth.session});
billing.startReconciliation();
const posts = createPostApi(config,{session:auth.session,canPublish:billing.canPublish});
const admin = createAdminApi(config);
const push=createPushApi(config,{session:auth.session});
push.start();
const prefix = '/local-offers/';
const types = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json', '.wasm': 'application/wasm',
  '.png': 'image/png', '.jpg': 'image/jpeg', '.svg': 'image/svg+xml',
  '.ttf': 'font/ttf', '.otf': 'font/otf', '.css': 'text/css',
};
if (!existsSync(path.join(root, 'index.html'))) {
  throw new Error('Build Flutter first: flutter build web --base-href /local-offers/');
}
http.createServer(async (req, res) => {
  const url = new URL(req.url, config.origin);
  try {
    if (await push.handle(req, res, url)) return;
    if (await billing.handle(req, res, url)) return;
    if (await admin.handle(req, res, url)) return;
    if (await posts.handle(req, res, url)) return;
    if (await auth.handle(req, res, url)) return;
  } catch (_) {
    if (!res.headersSent) res.writeHead(500, {'Content-Type':'application/json','Cache-Control':'no-store'});
    res.end(JSON.stringify({error:'The server could not complete this request.'}));
    return;
  }
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    res.writeHead(405).end();
    return;
  }
  try {
    const pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname);
    if (pathname === '/' || pathname === '/local-offers') {
      res.writeHead(302, { Location: prefix }).end();
      return;
    }
    if (!pathname.startsWith(prefix)) {
      res.writeHead(404).end();
      return;
    }
    let relative = pathname.slice(prefix.length) || 'index.html';
    if(relative==='admin'||relative==='admin/')relative='admin/index.html';
    const file = path.resolve(root, relative);
    if (!file.startsWith(root)) {
      res.writeHead(403).end();
      return;
    }
    if (!(await stat(file)).isFile()) {
      res.writeHead(404).end();
      return;
    }
    res.writeHead(200, {
      'Content-Type': types[path.extname(file)] || 'application/octet-stream',
      'Cache-Control': 'no-cache',
      ...(relative.startsWith('admin/') ? {'Content-Security-Policy': "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' blob: data:; connect-src 'self'; font-src 'self'; frame-ancestors 'self'; base-uri 'self'",'Referrer-Policy':'no-referrer','X-Content-Type-Options':'nosniff'} : {}),
    });
    if (req.method === 'HEAD') res.end();
    else createReadStream(file).on('error', () => res.destroy()).pipe(res);
  } catch {
    res.writeHead(404).end();
  }
}).listen(port, config.host, () => {
  console.log(`Original Flutter app: http://127.0.0.1:${port}${prefix}`);
});
