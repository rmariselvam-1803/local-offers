import { mkdirSync, copyFileSync, cpSync, readdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const root = fileURLToPath(new URL('../',import.meta.url));
const name = `local-offers-${new Date().toISOString().replace(/[:.]/g,'-')}`;
const output = path.join(root,'release',name);
mkdirSync(path.join(root,'release'),{recursive:true});
mkdirSync(output);
mkdirSync(path.join(output,'server'));
mkdirSync(path.join(output,'scripts'));
mkdirSync(path.join(output,'Mobile','build'),{recursive:true});
for (const file of ['package.json','package-lock.json','.env.example']) copyFileSync(path.join(root,file),path.join(output,file));
for (const file of readdirSync(path.join(root,'server'))) {
  if ((file.endsWith('.mjs') && !file.endsWith('.test.mjs')) || ['DEPLOY.md','ADMIN_API.md','PAYMENTS.md','NOTIFICATIONS.md'].includes(file)) copyFileSync(path.join(root,'server',file),path.join(output,'server',file));
}
copyFileSync(path.join(root,'scripts','preview-flutter.mjs'),path.join(output,'scripts','preview-flutter.mjs'));
copyFileSync(path.join(root,'scripts','bootstrap-admin.mjs'),path.join(output,'scripts','bootstrap-admin.mjs'));
copyFileSync(path.join(root,'scripts','verify-live-billing.mjs'),path.join(output,'scripts','verify-live-billing.mjs'));
cpSync(path.join(root,'Mobile','build','web'),path.join(output,'Mobile','build','web'),{recursive:true});
console.log(output);

