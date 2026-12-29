import {createHmac,timingSafeEqual} from 'node:crypto';
import {billingError} from './billing-store.mjs';
export function signatureMatches(value,signature,secret){if(typeof signature!=='string'||!/^[a-f0-9]{64}$/i.test(signature)||!secret)return false;return timingSafeEqual(createHmac('sha256',secret).update(value).digest(),Buffer.from(signature,'hex'));}
export class RazorpayGateway{
 constructor(config){this.config=config;}
 async request(method,path,body){let response;try{response=await fetch('https://api.razorpay.com/v1'+path,{method,headers:{Authorization:'Basic '+Buffer.from(`${this.config.keyId}:${this.config.keySecret}`).toString('base64'),'Content-Type':'application/json'},body:body?JSON.stringify(body):undefined,signal:AbortSignal.timeout(20000)});}catch{throw billingError(503,'Payment gateway is unavailable. Check payment status before retrying.');}if(!response.ok)throw billingError(503,'The payment gateway could not complete this request. Please try Check payment.');try{return await response.json();}catch{throw billingError(502,'Could not read the gateway response.');}}
 create(order){return this.request('POST','/orders',{amount:order.amount,currency:'INR',receipt:order.id,notes:{app:'local-offers',billing_id:order.id}});}
 async find(receipt){const result=await this.request('GET','/orders?receipt='+encodeURIComponent(receipt)+'&count=100');return result.items?.find(o=>o.receipt===receipt&&o.notes?.app==='local-offers')||null;}
 payments(id){return this.request('GET','/orders/'+encodeURIComponent(id)+'/payments');}
 payment(id){return this.request('GET','/payments/'+encodeURIComponent(id));}
}
