import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const envFile = fileURLToPath(new URL('../.env', import.meta.url));
if (existsSync(envFile)) process.loadEnvFile(envFile);
const razorpayFile=process.env.RAZORPAY_CONFIG_PATH||fileURLToPath(new URL('../.razorpay.local',import.meta.url));
if(existsSync(razorpayFile))process.loadEnvFile(razorpayFile);
const firebaseFile=process.env.FIREBASE_CONFIG_PATH||fileURLToPath(new URL('../.firebase.local',import.meta.url));
if(existsSync(firebaseFile))process.loadEnvFile(firebaseFile);

export function loadConfig(env = process.env) {
  const origin = new URL(env.APP_ORIGIN || 'http://127.0.0.1:5173');
  if (!['http:', 'https:'].includes(origin.protocol) || origin.pathname !== '/' || origin.search || origin.hash || origin.username || origin.password) throw new Error('APP_ORIGIN must be a plain http(s) origin without a path.');
  const local = ['127.0.0.1', 'localhost', '[::1]'].includes(origin.hostname);
  if (origin.protocol !== 'https:' && !local) throw new Error('Use HTTPS for a public deployment.');
  return {
    origin: origin.origin,
    port: Number(env.PORT || origin.port || (origin.protocol === 'https:' ? 443 : 80)),
    host: env.HOST || '127.0.0.1',
    secure: origin.protocol === 'https:',
    // Dedicated Local Offers Web client in the user's VEEGOOD account. Public identifier.
    googleClientId: env.GOOGLE_CLIENT_ID || '876319259598-tlpj4cmppikje7clrtgj8v77cjgapb1c.apps.googleusercontent.com',
    database: env.AUTH_DB_PATH || fileURLToPath(new URL('./data/auth.sqlite', import.meta.url)),
    sessionSeconds: 7 * 24 * 60 * 60,
    razorpay:{keyId:env.RAZORPAY_KEY_ID||'',keySecret:env.RAZORPAY_KEY_SECRET||'',webhookSecret:env.RAZORPAY_WEBHOOK_SECRET||''},
    firebase:{web:env.FIREBASE_WEB_CONFIG?JSON.parse(env.FIREBASE_WEB_CONFIG):null,vapidKey:env.FIREBASE_VAPID_KEY||'',credentialsPath:env.FIREBASE_CREDENTIALS_PATH||''},
  };
}
