// Credentials stay in memory and are never included in command arguments or logs.
import { Client } from 'ssh2';
import { readFileSync, writeFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { homedir } from 'node:os';
import path from 'node:path';

const host = '65.21.178.153';
const mode = process.argv[2] || 'inspect';
const fileArg = process.argv.indexOf('--password-file');
const credentialFile = fileArg >= 0 ? process.argv[fileArg + 1] : path.resolve('.ssh-password.local');
const bytes = readFileSync(credentialFile);
let password = bytes[0] === 0xff && bytes[1] === 0xfe ? bytes.toString('utf16le') : bytes.toString('utf8');
password = password.replace(/^\uFEFF/, '').replace(/[\r\n]+$/, '');
if (!password || password.length > 1024 || /[\r\n]/.test(password)) throw new Error('The credential file must contain only the current SSH password on one line.');

const knownHosts = readFileSync(path.join(homedir(), '.ssh', 'known_hosts'), 'utf8');
const trusted = new Set();
const trustedTypes = new Set();
for (const line of knownHosts.split(/\r?\n/)) {
  const [hosts, type, key] = line.trim().split(/\s+/);
  if (!key || !hosts?.split(',').some(h => [host,`[${host}]:22`,'freshlyfish.starlosoft.com'].includes(h))) continue;
  if (!type.startsWith('ssh-') && !type.startsWith('ecdsa-')) continue;
  trusted.add(createHash('sha256').update(Buffer.from(key,'base64')).digest('hex'));
  if (type === 'ssh-rsa') { trustedTypes.add('rsa-sha2-512'); trustedTypes.add('rsa-sha2-256'); }
  else trustedTypes.add(type);
}
if (!trusted.size) throw new Error('No trusted Freshlyfish SSH host key exists in known_hosts. Verify the host key before deployment.');

const commands = {
  'configure-firebase': 'install -o localoffers -g localoffers -m 0600 /root/local-offers-firebase-service-account.json /var/lib/local-offers/firebase-service-account.json && install -o localoffers -g localoffers -m 0600 /root/local-offers-firebase.env /var/lib/local-offers/firebase.env && systemctl restart local-offers.service',
  'verify-firebase': `cd /opt/local-offers/current && /opt/local-offers/runtime/current/bin/node --input-type=module <<'JS'
import {loadConfig} from './server/config.mjs';
import {readFileSync} from 'node:fs';
import {GoogleAuth} from 'google-auth-library';
try {
 const config=loadConfig(), f=config.firebase, credentials=JSON.parse(readFileSync(f.credentialsPath,'utf8'));
 if(credentials.project_id!==f.web.projectId||f.web.projectId!=='local-offers-a1c09')throw Error('project_mismatch');
 const auth=new GoogleAuth({credentials,scopes:['https://www.googleapis.com/auth/firebase.messaging']});
 const client=await auth.getClient();
 await client.request({url:'https://fcm.googleapis.com/v1/projects/'+f.web.projectId+'/messages:send',method:'POST',data:{validate_only:true,message:{topic:'local-offers-verification',data:{title:'Local Offers setup validation',body:'Dry run only'}}},timeout:20000});
 console.log(JSON.stringify({project:f.web.projectId,credentialAccepted:true,fcmDryRunPassed:true,actualNotificationSent:false}));
}catch(error){console.log(JSON.stringify({fcmDryRunPassed:false,status:error.response?.status||null,reason:error.response?.data?.error?.status||'Configuration verification failed',actualNotificationSent:false}));process.exitCode=1;}
JS`,
  'inspect-firebase': "find /var/www /var/lib /opt -maxdepth 6 -type f \\( -iname '*firebase*' -o -iname '*google-services*' -o -iname '*service-account*' \\) -not -path '*/node_modules/*' -not -path '*/releases/*' 2>/dev/null | head -60",
  'configure-payments': 'install -o localoffers -g localoffers -m 0600 /root/local-offers-razorpay.env /var/lib/local-offers/razorpay.env',
  'verify-billing': 'cd /opt/local-offers/current && /opt/local-offers/runtime/current/bin/node scripts/verify-live-billing.mjs',
  'bootstrap-admin': "cd /var/lib/local-offers && runuser -u localoffers -- /opt/local-offers/runtime/current/bin/node /opt/local-offers/current/scripts/bootstrap-admin.mjs",
  'verify-admin': '/opt/local-offers/runtime/current/bin/node /root/verify-live-admin.mjs',
  'data-counts': "python3 - <<'PY'\nimport sqlite3,json\nwith sqlite3.connect('file:/var/lib/local-offers/auth.sqlite?mode=ro',uri=True) as db:\n print(json.dumps({t:db.execute('SELECT count(*) FROM '+t).fetchone()[0] for t in ['users','posts','post_media']}))\nPY",
  'verify-posts': '/opt/local-offers/runtime/current/bin/node /root/verify-live-posts.mjs',
  'verify-phone-password': 'python3 /root/verify-phone-password.py',
  'verify-phone-storage': "python3 - <<'PY'\nimport sqlite3,json\nwith sqlite3.connect('file:/var/lib/local-offers/auth.sqlite?mode=ro',uri=True) as db:\n    row=db.execute('SELECT count(*),coalesce(sum(verified),0) FROM phone_profiles').fetchone()\n    print(json.dumps({'phoneProfilesStored':row[0],'verifiedPhoneProfiles':row[1]}))\nPY",
  'configure-google': "python3 - <<'PY'\nfrom pathlib import Path\np=Path('/opt/local-offers/current/.env')\nlines=[line for line in p.read_text().splitlines() if not line.startswith('GOOGLE_CLIENT_ID=')]\nlines.append('GOOGLE_CLIENT_ID=876319259598-tlpj4cmppikje7clrtgj8v77cjgapb1c.apps.googleusercontent.com')\np.write_text('\\n'.join(lines)+'\\n')\nprint('Dedicated Local Offers Google client configured.')\nPY\nsystemctl restart local-offers.service",
  'verify-existing': "curl -s -o /dev/null -w 'FreshlyAPI=%{http_code}\\n' https://freshlyfish.starlosoft.com/freshly_api/health.php; curl -s -o /dev/null -w 'ExistingApp=%{http_code}\\n' https://freshlyfish.starlosoft.com/app/; curl -s -o /dev/null -w 'Beyond=%{http_code}\\n' https://freshlyfish.starlosoft.com/beyond/; curl -s -o /dev/null -w 'LocalOffers=%{http_code}\\n' https://freshlyfish.starlosoft.com/local-offers/; systemctl is-active nginx php8.3-fpm local-offers; stat -c '%a %U:%G' /var/lib/local-offers /var/lib/local-offers/auth.sqlite; ss -ltn | grep ':5183 ' ",
  'inspect-web': "cat /etc/nginx/sites-available/freshly_api; ls -ld /opt/local-offers /var/lib/local-offers /var/www/* 2>/dev/null; find /var/www -maxdepth 4 -type d -name local-offers 2>/dev/null; python3 --version; df -h /; ss -ltn | head -18; systemctl list-unit-files --type=service | grep -E 'local-offers|freshly|php'",
  inspect: "hostname; uname -m; command -v node || true; node --version 2>/dev/null || true; command -v python3; systemctl is-active nginx apache2 2>/dev/null || true; ls /etc/nginx/sites-enabled 2>/dev/null; grep -R -l 'freshlyfish.starlosoft.com' /etc/nginx/sites-available /etc/nginx/conf.d 2>/dev/null; ss -ltn | grep -E ':5183 |:5173 ' || true",
  run: 'python3 /root/deploy-freshlyfish.py',
  verify: "curl -fsS https://freshlyfish.starlosoft.com/local-offers/api/health; echo; curl -s -o /dev/null -w 'AnonymousSession=%{http_code}\\n' https://freshlyfish.starlosoft.com/local-offers/api/auth/me; systemctl is-active local-offers.service nginx; sha256sum /opt/local-offers/current/Mobile/build/web/main.dart.js",
};
const client = new Client();
client.on('error', error => {
  console.error(`SSH failed (${error.level || error.code || 'connection'}). No credential values were logged.`);
  process.exitCode = 1;
});
client.on('ready', () => {
  password = '';
  if(mode==='upload-firebase'){
    client.sftp((error,sftp)=>{
      if(error){process.exitCode=1;client.end();return;}
      const files=[['.firebase-service-account.local','/root/local-offers-firebase-service-account.json'],['.firebase.local','/root/local-offers-firebase.env']];
      const upload=index=>{if(index===files.length){console.log('Private Local Offers Firebase configuration uploaded. No credential values printed.');client.end();return;}sftp.fastPut(path.resolve(files[index][0]),files[index][1],{mode:0o600},error=>{if(error){console.error('Firebase upload failed.');process.exitCode=1;client.end();return;}upload(index+1);});};upload(0);
    });return;
  }
  if(mode==='download-admin'||mode==='compare-admin'){
    client.sftp((error,sftp)=>{
      if(error){console.error('Could not open SFTP.');process.exitCode=1;client.end();return;}
      sftp.readFile('/var/lib/local-offers/.admin-credentials.local',(error,data)=>{
        if(error){console.error('Administrator credential file is unavailable.');process.exitCode=1;client.end();return;}
        try{
          if(mode==='compare-admin'){
            const live=readFileSync(path.resolve('.admin-freshlyfish-credentials.local'));
            const preview=readFileSync(path.resolve('.admin-credentials.local'));
            console.log(JSON.stringify({liveCredentialFileMatchesServer:live.equals(data),previewCredentialDiffersFromServer:!preview.equals(data)}));
            live.fill(0);preview.fill(0);
          }else{const target=path.resolve('.admin-freshlyfish-credentials.local');writeFileSync(target,data,{flag:'wx',mode:0o600});console.log(`Live admin credentials saved to ${target}. No password was printed.`);}
        }
        catch{console.error('Could not save credentials; an existing local file was not overwritten.');process.exitCode=1;}
        finally{data.fill(0);client.end();}
      });
    });return;
  }
  if (mode === 'upload-payments') {
    client.sftp((error,sftp)=>{if(error){process.exitCode=1;client.end();return;}sftp.fastPut(path.resolve('.razorpay.local'),'/root/local-offers-razorpay.env',{mode:0o600},error=>{if(error){console.error('Payment configuration upload failed.');process.exitCode=1;}else console.log('Private Local Offers gateway configuration uploaded. No credentials were printed.');client.end();});});return;
  }
  if (mode === 'upload' || mode === 'upload-script' || mode === 'upload-privacy' || mode === 'upload-auth') {
    client.sftp((error,sftp) => {
      if (error) { console.error('Could not open SFTP.'); process.exitCode=1; client.end(); return; }
      const files = mode === 'upload-auth' ? [['server/auth-api.mjs','/opt/local-offers/current/server/auth-api.mjs'],['server/config.mjs','/opt/local-offers/current/server/config.mjs']] : mode === 'upload-privacy' ? [['Mobile/web/privacy.html','/opt/local-offers/current/Mobile/build/web/privacy.html']] : mode === 'upload-script' ? [['server/deploy-freshlyfish.py','/root/deploy-freshlyfish.py']] : [['release/local-offers-live.zip','/root/local-offers-live.zip'],['server/deploy-freshlyfish.py','/root/deploy-freshlyfish.py'],['server/verify-phone-password.py','/root/verify-phone-password.py'],['scripts/verify-live-posts.mjs','/root/verify-live-posts.mjs'],['scripts/verify-live-admin.mjs','/root/verify-live-admin.mjs']];
      const upload = index => {
        if(index === files.length) { console.log('Release files uploaded.'); client.end(); return; }
        sftp.fastPut(path.resolve(files[index][0]),files[index][1],error => {
          if(error) { console.error('Release upload failed.'); process.exitCode=1; client.end(); return; }
          upload(index+1);
        });
      };
      upload(0);
    });
    return;
  }
  const command = commands[mode];
  if(!command) { console.error('Unknown deployment step.'); process.exitCode=1; client.end(); return; }
  client.exec(command,(error,stream) => {
    if(error) { console.error('Could not execute deployment command.'); process.exitCode=1; client.end(); return; }
    stream.on('data',chunk => process.stdout.write(chunk));
    stream.stderr.on('data',chunk => process.stderr.write(chunk));
    stream.on('close',code => { if(code) process.exitCode=code; client.end(); });
  });
});
let queriedMethods = false;
let triedKeyboard = false;
const authDiagnostic = mode === 'auth-methods' ? {
  authHandler(methods) {
    if (!queriedMethods) { queriedMethods = true; return 'none'; }
    console.log('Server authentication methods:', (methods || []).join(', '));
    if (!triedKeyboard && methods?.includes('keyboard-interactive')) {
      triedKeyboard = true;
      return 'keyboard-interactive';
    }
    return false;
  },
} : {};
client.on('keyboard-interactive', (_name, _instructions, _lang, prompts, finish) => {
  if (prompts.length === 1 && !prompts[0].echo && /password/i.test(prompts[0].prompt)) finish([password]);
  else { console.error('Interactive authentication needs a non-password response.'); finish([]); }
});
client.connect({host,port:22,username:'root',password,readyTimeout:20000,hostHash:'sha256',hostVerifier:hash => trusted.has(hash),algorithms:{serverHostKey:[...trustedTypes]},...authDiagnostic});

