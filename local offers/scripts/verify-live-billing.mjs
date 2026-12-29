// Read-only gateway authentication check. Never creates an order or charges money.
import {loadConfig} from '../server/config.mjs';
import assert from 'node:assert/strict';
const config=loadConfig();const c=config.razorpay;
assert.ok(c.keyId.startsWith('rzp_live_')&&c.keySecret);
const response=await fetch('https://api.razorpay.com/v1/orders?count=1',{headers:{Authorization:'Basic '+Buffer.from(`${c.keyId}:${c.keySecret}`).toString('base64')},signal:AbortSignal.timeout(20000)});
assert.equal(response.status,200,'Razorpay credential check failed');
// Discard merchant data without printing it.
await response.arrayBuffer();
if(!process.argv.includes('--gateway-only')){
 const health=await fetch(config.origin+'/local-offers/api/health');assert.equal(health.status,200);
 const anonymous=await fetch(config.origin+'/local-offers/api/billing/status');assert.equal(anonymous.status,401);
}
console.log(JSON.stringify({liveGatewayCredentialsAccepted:true,appChecks:!process.argv.includes('--gateway-only'),realPaymentAttempted:false,merchantSettingsModified:false}));
