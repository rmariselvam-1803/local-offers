import { randomBytes, scrypt, timingSafeEqual } from 'node:crypto';
import { promisify } from 'node:util';

const derive = promisify(scrypt);
const options = { N:32768, r:8, p:3, maxmem:64*1024*1024 };
export const validPassword = password => typeof password === 'string' && password.length >= 8 && password.length <= 128;
export async function hashPassword(password) {
  const salt = randomBytes(16);
  const hash = await derive(password,salt,32,options);
  return `scrypt$32768$8$3$${salt.toString('hex')}$${hash.toString('hex')}`;
}
export async function verifyPassword(password, stored) {
  if (!validPassword(password) || typeof stored !== 'string') return false;
  const parts = stored.split('$');
  if (parts.length!==6 || parts.slice(0,4).join('$')!=='scrypt$32768$8$3' || !/^[a-f0-9]{32}$/.test(parts[4]) || !/^[a-f0-9]{64}$/.test(parts[5])) return false;
  const hash = await derive(password,Buffer.from(parts[4],'hex'),32,options);
  return timingSafeEqual(hash,Buffer.from(parts[5],'hex'));
}
