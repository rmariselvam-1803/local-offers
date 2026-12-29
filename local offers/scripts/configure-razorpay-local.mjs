import {readFileSync,writeFileSync,existsSync} from 'node:fs';
import {parseEnv} from 'node:util';
import {randomBytes} from 'node:crypto';
const source=parseEnv(readFileSync('D:/ai-filder/bkup/Learnly/backend/.env','utf8'));
const key=source.RAZORPAY_LIVE_KEY_ID,secret=source.RAZORPAY_LIVE_KEY_SECRET;
if(!key?.startsWith('rzp_live_')||!secret||secret.length<10)throw Error('The referenced live gateway configuration is incomplete.');
if(existsSync('.razorpay.local')){console.log('Local Offers gateway config already exists; no credentials were replaced.');}
else{writeFileSync('.razorpay.local',`RAZORPAY_KEY_ID=${key}\nRAZORPAY_KEY_SECRET=${secret}\nRAZORPAY_WEBHOOK_SECRET=${randomBytes(32).toString('hex')}\n`,{flag:'wx',mode:0o600});console.log('Local Offers live Razorpay configuration saved outside source/release archives. Learnly was not modified.');}
