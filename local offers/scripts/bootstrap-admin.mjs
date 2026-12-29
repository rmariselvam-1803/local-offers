// Server-local bootstrap only. There is deliberately no public administrator signup.
import {randomBytes} from 'node:crypto';
import {writeFileSync,unlinkSync} from 'node:fs';
import path from 'node:path';
import {loadConfig} from '../server/config.mjs';
import {AuthStore} from '../server/auth-store.mjs';
import {PostStore} from '../server/post-store.mjs';
import {AdminStore} from '../server/admin-store.mjs';
const config=loadConfig();const auth=new AuthStore(config.database),posts=new PostStore(config.database),admin=new AdminStore(config.database);
const output=path.resolve('.admin-credentials.local');let wrote=false;
try{
 if(admin.db.prepare('SELECT 1 FROM administrators LIMIT 1').get())throw new Error('Administrator already configured. Existing credentials were not changed.');
 const username='admin',password=randomBytes(24).toString('base64url');
 writeFileSync(output,`Username: ${username}\nPassword: ${password}\n`,{flag:'wx',mode:0o600});wrote=true;
 await admin.bootstrap(username,password);
 console.log(`Administrator created. Credentials saved privately to ${output}. No password was printed.`);
}catch(error){if(wrote)unlinkSync(output);console.error(error.message);process.exitCode=1;}finally{admin.close();posts.close();auth.close();}
