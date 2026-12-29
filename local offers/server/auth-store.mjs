import { DatabaseSync } from 'node:sqlite';
import { mkdirSync } from 'node:fs';
import path from 'node:path';
import { createHash, randomBytes } from 'node:crypto';
import { hashPassword, verifyPassword, validPassword } from './password.mjs';
import { managementSchema, accountAllowed, assertAccountAllowed } from './admin-schema.mjs';

export const secret = () => randomBytes(32).toString('base64url');
const digest = value => createHash('sha256').update(value).digest('hex');

export class AuthStore {
  constructor(file) {
    if (file !== ':memory:') mkdirSync(path.dirname(file), { recursive: true, mode: 0o700 });
    this.db = new DatabaseSync(file);
    this.db.exec(`PRAGMA foreign_keys=ON; PRAGMA journal_mode=WAL;
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY, google_sub TEXT NOT NULL UNIQUE,
        email TEXT NOT NULL, name TEXT NOT NULL, picture TEXT NOT NULL,
        created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
      );
      CREATE TABLE IF NOT EXISTS login_challenges (
        token_hash TEXT PRIMARY KEY, nonce TEXT NOT NULL, role TEXT NOT NULL,
        request_id TEXT NOT NULL, expires_at INTEGER NOT NULL
      );
      CREATE TABLE IF NOT EXISTS sessions (
        token_hash TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        role TEXT NOT NULL, expires_at INTEGER NOT NULL
      );
      CREATE TABLE IF NOT EXISTS phone_profiles (
        user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        phone TEXT NOT NULL CHECK(length(phone)=10 AND phone NOT GLOB '*[^0-9]*'),
        verified INTEGER NOT NULL DEFAULT 0 CHECK(verified=0)
      );
      CREATE TABLE IF NOT EXISTS phone_accounts (
        phone TEXT PRIMARY KEY CHECK(length(phone)=10 AND phone NOT GLOB '*[^0-9]*'),
        user_id TEXT NOT NULL UNIQUE REFERENCES phone_profiles(user_id) ON DELETE CASCADE,
        password_hash TEXT,
        failed_attempts INTEGER NOT NULL DEFAULT 0,
        locked_until INTEGER NOT NULL DEFAULT 0
      );
      CREATE INDEX IF NOT EXISTS session_expiry ON sessions(expires_at);
      CREATE INDEX IF NOT EXISTS challenge_expiry ON login_challenges(expires_at);`);
    managementSchema(this.db);
    this.db.exec('INSERT OR IGNORE INTO user_roles SELECT user_id,role FROM sessions');
    // Preserve all old profiles/sessions. For legacy duplicates, the earliest profile
    // becomes the stable account for that number; no user data is deleted.
    this.db.exec(`INSERT OR IGNORE INTO phone_accounts(phone,user_id)
      SELECT p.phone,p.user_id FROM phone_profiles p JOIN users u ON u.id=p.user_id
      ORDER BY u.created_at,u.id`);
  }
  clean(now = Date.now()) {
    this.db.prepare('DELETE FROM sessions WHERE expires_at <= ?').run(now);
    this.db.prepare('DELETE FROM login_challenges WHERE expires_at <= ?').run(now);
  }
  challenge(role, requestId) {
    this.clean();
    const token = secret(), nonce = secret();
    this.db.prepare('INSERT INTO login_challenges (token_hash,nonce,role,request_id,expires_at) VALUES (?,?,?,?,?)').run(digest(token), nonce, role, requestId, Date.now() + 5 * 60 * 1000);
    return { token, nonce };
  }
  consumeChallenge(token) {
    if (!token || token.length > 256) return null;
    const hash = digest(token);
    const row = this.db.prepare('DELETE FROM login_challenges WHERE token_hash = ? RETURNING *').get(hash);
    return row && row.expires_at > Date.now() ? row : null;
  }
  createSession(profile, role, seconds) {
    const now = Date.now();
    const id = secret();
    this.db.prepare(`INSERT INTO users VALUES (?,?,?,?,?,?,?)
      ON CONFLICT(google_sub) DO UPDATE SET email=excluded.email, name=excluded.name,
      picture=excluded.picture, updated_at=excluded.updated_at`).run(id, profile.sub, profile.email, profile.name || profile.email.split('@')[0], profile.picture || '', now, now);
    const user = this.db.prepare('SELECT id,email,name,picture FROM users WHERE google_sub = ?').get(profile.sub);
    assertAccountAllowed(this.db,user.id);
    this.db.prepare('INSERT OR IGNORE INTO user_roles VALUES (?,?)').run(user.id,role);
    const token = secret();
    this.db.prepare('INSERT INTO sessions VALUES (?,?,?,?)').run(digest(token), user.id, role, now + seconds * 1000);
    return { token, user, role };
  }
  async createPhoneSession(phone, password, role, seconds, currentToken) {
    if (typeof phone !== 'string' || !/^\d{10}$/.test(phone) || !['customer','owner'].includes(role)) throw new Error('Invalid phone profile');
    if (!validPassword(password)) throw Object.assign(new Error('Use a password with 8 to 128 characters.'),{status:400});
    this.clean();
    let account = this.db.prepare('SELECT * FROM phone_accounts WHERE phone=?').get(phone);
    if (account?.locked_until > Date.now()) throw Object.assign(new Error('Too many incorrect passwords. Try again in 15 minutes.'),{status:429});
    const current = this.session(currentToken);
    if (account && !account.password_hash && current?.user.id !== account.user_id) {
      throw Object.assign(new Error('This existing account needs a password. Open it on its already signed-in device to set one, or contact support.'),{status:409});
    }
    const expectedHash = account?.password_hash;
    if (expectedHash && !await verifyPassword(password,expectedHash)) {
      this.db.prepare(`UPDATE phone_accounts SET failed_attempts=failed_attempts+1,
        locked_until=CASE WHEN failed_attempts+1>=5 THEN ? ELSE 0 END WHERE phone=?`).run(Date.now()+15*60*1000,phone);
      throw Object.assign(new Error('Mobile number or password is incorrect.'),{status:401});
    }
    const newHash = expectedHash ? null : await hashPassword(password);
    const token = secret(), now = Date.now();
    this.db.exec('BEGIN IMMEDIATE');
    try {
      // Re-read after asynchronous hashing so concurrent first sign-ups cannot create duplicates.
      const latest = this.db.prepare('SELECT * FROM phone_accounts WHERE phone=?').get(phone);
      if ((latest?.password_hash || null) !== (expectedHash || null) || (!account && latest)) {
        throw Object.assign(new Error('Account setup changed. Please enter your password again.'),{status:409});
      }
      if (!account) {
        const id = secret();
        this.db.prepare('INSERT INTO users VALUES (?,?,?,?,?,?,?)').run(id,`phone:${id}`,'','Local Offers User','',now,now);
        this.db.prepare('INSERT INTO phone_profiles(user_id,phone) VALUES (?,?)').run(id,phone);
        this.db.prepare('INSERT INTO phone_accounts(phone,user_id,password_hash) VALUES (?,?,?)').run(phone,id,newHash);
        account = {user_id:id};
      } else {
        assertAccountAllowed(this.db,account.user_id);
        this.db.prepare('UPDATE phone_accounts SET password_hash=coalesce(password_hash,?),failed_attempts=0,locked_until=0 WHERE phone=?').run(newHash,phone);
        // Password setup invalidates old passwordless sessions for this account.
        if (!expectedHash) this.db.prepare('DELETE FROM sessions WHERE user_id=?').run(account.user_id);
      }
      const user = {...this.db.prepare('SELECT id,email,name,picture FROM users WHERE id=?').get(account.user_id),phone,phoneVerified:false,provider:'phone',passwordSet:true};
      this.db.prepare('INSERT OR IGNORE INTO user_roles VALUES (?,?)').run(user.id,role);
      this.db.prepare('INSERT INTO sessions VALUES (?,?,?,?)').run(digest(token),user.id,role,now+seconds*1000);
      this.db.exec('COMMIT');
      return {token,user,role};
    } catch(error) { this.db.exec('ROLLBACK'); throw error; }
  }
  session(token) {
    if (!token || token.length > 256) return null;
    const row = this.db.prepare(`SELECT u.id,u.email,u.name,u.picture,s.role FROM sessions s
      JOIN users u ON u.id=s.user_id WHERE s.token_hash=? AND s.expires_at>?`).get(digest(token), Date.now());
    if (!row || !accountAllowed(this.db,row.id)) return null;
    const { role, ...user } = row;
    const phone = this.db.prepare('SELECT phone FROM phone_profiles WHERE user_id=?').get(user.id);
    if (phone) {
      const account=this.db.prepare('SELECT password_hash FROM phone_accounts WHERE user_id=?').get(user.id);
      Object.assign(user,{phone:phone.phone,phoneVerified:false,provider:'phone',passwordSet:!!account?.password_hash});
    }
    return { user, role };
  }
  logout(token) {
    if (token && token.length <= 256) this.db.prepare('DELETE FROM sessions WHERE token_hash=?').run(digest(token));
  }
  close() { this.db.close(); }
}
