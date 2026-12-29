// Additive controls: archive records without deleting identities or uploaded media.
export function managementSchema(db) {
  db.exec(`CREATE TABLE IF NOT EXISTS account_controls (
    user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,status TEXT NOT NULL DEFAULT 'Active',area TEXT NOT NULL DEFAULT '',deleted_at INTEGER
  );
  CREATE TABLE IF NOT EXISTS user_roles (
    user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,role TEXT NOT NULL,PRIMARY KEY(user_id,role)
  );
  CREATE TABLE IF NOT EXISTS managed_shops (
    id TEXT PRIMARY KEY,owner_id TEXT NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,name TEXT NOT NULL,
    area TEXT NOT NULL DEFAULT '',category TEXT NOT NULL,status TEXT NOT NULL DEFAULT 'Active',created_at INTEGER NOT NULL,deleted_at INTEGER
  );
  CREATE TABLE IF NOT EXISTS post_controls (
    post_id TEXT PRIMARY KEY REFERENCES posts(id) ON DELETE CASCADE,status TEXT NOT NULL DEFAULT 'Active',deleted_at INTEGER
  );
  CREATE TABLE IF NOT EXISTS administrators (
    id TEXT PRIMARY KEY,username TEXT NOT NULL UNIQUE,password_hash TEXT NOT NULL,created_at INTEGER NOT NULL,
    failed_attempts INTEGER NOT NULL DEFAULT 0,locked_until INTEGER NOT NULL DEFAULT 0
  );
  CREATE TABLE IF NOT EXISTS admin_sessions (
    token_hash TEXT PRIMARY KEY,admin_id TEXT NOT NULL REFERENCES administrators(id) ON DELETE CASCADE,expires_at INTEGER NOT NULL
  );
  CREATE TABLE IF NOT EXISTS admin_audit (
    id INTEGER PRIMARY KEY,admin_id TEXT NOT NULL REFERENCES administrators(id) ON DELETE CASCADE,action TEXT NOT NULL,
    entity TEXT NOT NULL,entity_id TEXT NOT NULL,created_at INTEGER NOT NULL
  );
  CREATE TABLE IF NOT EXISTS admin_preferences (
    admin_id TEXT PRIMARY KEY REFERENCES administrators(id) ON DELETE CASCADE,value TEXT NOT NULL
  );
  CREATE INDEX IF NOT EXISTS admin_sessions_expiry ON admin_sessions(expires_at);`);
}
export const accountAllowed=(db,id)=>!db.prepare("SELECT 1 FROM account_controls WHERE user_id=? AND (status!='Active' OR deleted_at IS NOT NULL)").get(id);
export function assertAccountAllowed(db,id) {
  if(!accountAllowed(db,id))throw Object.assign(new Error('This account is inactive. Contact support.'),{status:403});
}
// Kept shared by feed/detail/media queries so archived content cannot leak by ID.
export const visiblePost=`NOT EXISTS (SELECT 1 FROM post_controls c WHERE c.post_id=p.id AND (c.status!='Active' OR c.deleted_at IS NOT NULL))
  AND NOT EXISTS (SELECT 1 FROM account_controls c WHERE c.user_id=p.owner_id AND (c.status!='Active' OR c.deleted_at IS NOT NULL))
  AND NOT EXISTS (SELECT 1 FROM managed_shops s WHERE s.owner_id=p.owner_id AND (s.status!='Active' OR s.deleted_at IS NOT NULL))`;

