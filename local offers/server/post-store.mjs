import { DatabaseSync } from 'node:sqlite';
import { createHash, randomUUID } from 'node:crypto';
import { managementSchema, visiblePost, assertAccountAllowed } from './admin-schema.mjs';
import {pushSchema} from './push-schema.mjs';

const mediaUrl = id => `/local-offers/api/media/${id}`;
export class PostStore {
  constructor(file) {
    this.db = new DatabaseSync(file);
    this.db.exec(`PRAGMA foreign_keys=ON; PRAGMA journal_mode=WAL;
      CREATE TABLE IF NOT EXISTS posts (
        id TEXT PRIMARY KEY, owner_id TEXT NOT NULL REFERENCES users(id), request_id TEXT NOT NULL,
        shop_name TEXT NOT NULL, title TEXT NOT NULL, category TEXT NOT NULL, price TEXT NOT NULL,
        details TEXT NOT NULL, show_price INTEGER NOT NULL, show_period INTEGER NOT NULL,
        start_date TEXT NOT NULL, end_date TEXT NOT NULL, created_at INTEGER NOT NULL,
        UNIQUE(owner_id,request_id)
      );
      CREATE TABLE IF NOT EXISTS post_media (
        id TEXT PRIMARY KEY, post_id TEXT NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
        kind TEXT NOT NULL CHECK(kind IN ('photo','music')), position INTEGER NOT NULL,
        mime TEXT NOT NULL, name TEXT NOT NULL, bytes BLOB NOT NULL
      );
      CREATE INDEX IF NOT EXISTS posts_recent ON posts(created_at DESC,id DESC);
      CREATE INDEX IF NOT EXISTS post_media_post ON post_media(post_id,kind,position);`);
    managementSchema(this.db);
    pushSchema(this.db);
    this.db.exec(`CREATE TABLE IF NOT EXISTS shop_follows (
      follower_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      shop_owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      PRIMARY KEY(follower_id, shop_owner_id)
    );
    CREATE INDEX IF NOT EXISTS shop_follows_owner ON shop_follows(shop_owner_id);
    CREATE TABLE IF NOT EXISTS shop_descriptions (
      owner_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
      description TEXT NOT NULL
    );
    CREATE TABLE IF NOT EXISTS shop_images (
      id TEXT PRIMARY KEY,
      owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      kind TEXT NOT NULL CHECK(kind IN ('avatar','banner')),
      mime TEXT NOT NULL,
      bytes BLOB NOT NULL,
      UNIQUE(owner_id,kind)
    );
    CREATE TABLE IF NOT EXISTS shop_locations (
      owner_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
      latitude REAL NOT NULL,
      longitude REAL NOT NULL
    );
    CREATE TABLE IF NOT EXISTS customer_photos (
      user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
      id TEXT NOT NULL, mime TEXT NOT NULL, bytes BLOB NOT NULL
    );
    CREATE TABLE IF NOT EXISTS customer_post_activity (
      user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      post_id TEXT NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
      kind TEXT NOT NULL CHECK(kind IN ('liked','saved','viewed')),
      updated_at INTEGER NOT NULL,
      PRIMARY KEY(user_id,post_id,kind)
    );`);
  }
  present(row, viewerId = '') {
    if(!row)return null;
    const files=this.db.prepare('SELECT id,kind,name FROM post_media WHERE post_id=? ORDER BY position,id').all(row.id);
    const music=files.find(f=>f.kind==='music');
    const shopKey = createHash('sha256').update(row.owner_id).digest('hex');
    const avatar = this.db.prepare("SELECT id FROM shop_images WHERE owner_id=? AND kind='avatar'").get(row.owner_id);
    const activity = viewerId ? this.db.prepare(
      "SELECT kind FROM customer_post_activity WHERE user_id=? AND post_id=? AND kind IN ('liked','saved')"
    ).all(viewerId,row.id) : [];
    return {id:row.id,shopKey,shopAvatarUrl:avatar ? mediaUrl(avatar.id) : null,
      liked:activity.some(item=>item.kind==='liked'),saved:activity.some(item=>item.kind==='saved'),
      canDelete:viewerId===row.owner_id,following:!!this.db.prepare(
      'SELECT 1 FROM shop_follows WHERE follower_id=? AND shop_owner_id=?'
    ).get(viewerId,row.owner_id),shop:row.shop_name,title:row.title,category:row.category,price:row.price,details:row.details,
      showPrice:!!row.show_price,showPeriod:!!row.show_period,startDate:row.start_date,endDate:row.end_date,
      createdAt:row.created_at,images:files.filter(f=>f.kind==='photo').map(f=>mediaUrl(f.id)),
      music:music ? {url:mediaUrl(music.id),name:music.name,clipSeconds:30} : null};
  }
  customerProfile(userId) {
    const activity = {liked:[], saved:[], viewed:[]};
    const rows = this.db.prepare(`SELECT p.*,a.kind FROM customer_post_activity a
      JOIN posts p ON p.id=a.post_id WHERE a.user_id=? AND ${visiblePost}
      ORDER BY a.updated_at DESC,p.id`).all(userId);
    for (const row of rows) activity[row.kind].push(this.present(row,userId));
    const shops = this.db.prepare(`SELECT s.id,s.name,s.area,i.id AS avatar
      FROM shop_follows f JOIN managed_shops s ON s.owner_id=f.shop_owner_id
      LEFT JOIN shop_images i ON i.owner_id=s.owner_id AND i.kind='avatar'
      WHERE f.follower_id=? AND s.status='Active' AND s.deleted_at IS NULL
      AND NOT EXISTS (SELECT 1 FROM account_controls c WHERE c.user_id=s.owner_id AND (c.status!='Active' OR c.deleted_at IS NOT NULL))
      ORDER BY s.name COLLATE NOCASE`).all(userId)
      .map(({avatar,...shop})=>({...shop,avatarUrl:avatar ? mediaUrl(avatar) : null}));
    const photo = this.db.prepare('SELECT id FROM customer_photos WHERE user_id=?').get(userId);
    return {...activity,shops,photoUrl:photo ? `/local-offers/api/customer/photo?v=${photo.id}` : null};
  }
  setCustomerActivity(userId, postId, kind, enabled) {
    if (!this.db.prepare(`SELECT 1 FROM posts p WHERE p.id=? AND ${visiblePost}`).get(postId)) return false;
    if (enabled) {
      this.db.prepare(`INSERT INTO customer_post_activity VALUES(?,?,?,?)
        ON CONFLICT(user_id,post_id,kind) DO UPDATE SET updated_at=excluded.updated_at`)
        .run(userId,postId,kind,Date.now());
    } else {
      this.db.prepare('DELETE FROM customer_post_activity WHERE user_id=? AND post_id=? AND kind=?')
        .run(userId,postId,kind);
    }
    return true;
  }
  saveCustomerPhoto(userId, mime, bytes) {
    const id = randomUUID();
    this.db.prepare(`INSERT INTO customer_photos VALUES(?,?,?,?)
      ON CONFLICT(user_id) DO UPDATE SET id=excluded.id,mime=excluded.mime,bytes=excluded.bytes`)
      .run(userId,id,mime,bytes);
    return `/local-offers/api/customer/photo?v=${id}`;
  }
  customerPhoto(userId, id) {
    return this.db.prepare('SELECT mime,bytes FROM customer_photos WHERE user_id=? AND id=?').get(userId,id);
  }
  get(id, viewerId) { return this.present(this.db.prepare(`SELECT p.* FROM posts p WHERE p.id=? AND ${visiblePost}`).get(id), viewerId); }
  archiveOwnedPost(id, ownerId) {
    const result = this.db.prepare(`INSERT INTO post_controls(post_id,deleted_at)
      SELECT id,? FROM posts WHERE id=? AND owner_id=?
      ON CONFLICT(post_id) DO UPDATE SET deleted_at=COALESCE(post_controls.deleted_at,excluded.deleted_at)`)
      .run(Date.now(),id,ownerId);
    return result.changes > 0;
  }
  shopForPost(id, viewerId = '') {
    const post = this.db.prepare(`SELECT p.owner_id, p.shop_name, p.category
      FROM posts p WHERE p.id=? AND ${visiblePost}`).get(id);
    if (!post) return null;
    return this.shopProfile(post.owner_id, viewerId, post);
  }
  search(query, mode, viewerId) {
    const shops = this.db.prepare(`SELECT s.id, s.name, s.area, s.category, i.id AS avatar
      FROM managed_shops s LEFT JOIN shop_images i ON i.owner_id=s.owner_id AND i.kind='avatar'
      WHERE s.status='Active' AND s.deleted_at IS NULL
      AND NOT EXISTS (SELECT 1 FROM account_controls c WHERE c.user_id=s.owner_id AND (c.status!='Active' OR c.deleted_at IS NOT NULL))
      AND instr(lower(CASE ? WHEN 'area' THEN s.area WHEN 'category' THEN s.category ELSE s.name END), lower(?)) > 0
      ORDER BY s.name COLLATE NOCASE, s.id LIMIT 50`).all(mode, query)
      .map(({avatar, ...shop}) => ({...shop, avatarUrl: avatar ? mediaUrl(avatar) : null}));
    const posts = mode === 'all' ? this.db.prepare(`SELECT p.* FROM posts p
      WHERE ${visiblePost} AND instr(lower(p.title || ' ' || p.details), lower(?)) > 0
      ORDER BY p.created_at DESC, p.id DESC LIMIT 50`).all(query)
      .map(row => this.present(row, viewerId)) : [];
    return {shops, posts};
  }
  nearby(latitude, longitude) {
    const radians = degrees => degrees * Math.PI / 180;
    const shops = this.db.prepare(`SELECT s.id,s.name,s.area,s.category,l.latitude,l.longitude,i.id AS avatar
      FROM managed_shops s JOIN shop_locations l ON l.owner_id=s.owner_id
      LEFT JOIN shop_images i ON i.owner_id=s.owner_id AND i.kind='avatar'
      WHERE s.status='Active' AND s.deleted_at IS NULL
      AND NOT EXISTS (SELECT 1 FROM account_controls c WHERE c.user_id=s.owner_id AND (c.status!='Active' OR c.deleted_at IS NOT NULL))`).all();
    return shops.map(({avatar, latitude: lat, longitude: lng, ...shop}) => {
      const a = Math.sin(radians(lat-latitude)/2)**2 +
        Math.cos(radians(latitude))*Math.cos(radians(lat))*Math.sin(radians(lng-longitude)/2)**2;
      return {...shop, avatarUrl: avatar ? mediaUrl(avatar) : null,
        distanceKm: 12742 * Math.asin(Math.sqrt(Math.min(1, a)))};
    }).filter(shop => shop.distanceKm <= 15)
      .sort((a,b) => a.distanceKm-b.distanceKm || a.name.localeCompare(b.name)).slice(0,50);
  }
  publicShop(id, viewerId) {
    const shop = this.db.prepare(`SELECT s.owner_id FROM managed_shops s WHERE s.id=?
      AND s.status='Active' AND s.deleted_at IS NULL
      AND NOT EXISTS (SELECT 1 FROM account_controls c WHERE c.user_id=s.owner_id AND (c.status!='Active' OR c.deleted_at IS NOT NULL))`).get(id);
    return shop ? this.shopProfile(shop.owner_id, viewerId) : null;
  }
  shopProfile(owner, viewerId, fallback) {
    const shop = this.db.prepare('SELECT name, area, category FROM managed_shops WHERE owner_id=?').get(owner);
    fallback ??= this.db.prepare(`SELECT p.shop_name, p.category FROM posts p
      WHERE p.owner_id=? AND ${visiblePost} ORDER BY p.created_at DESC LIMIT 1`).get(owner);
    const description = this.db.prepare('SELECT description FROM shop_descriptions WHERE owner_id=?').get(owner);
    const images = this.db.prepare('SELECT id,kind FROM shop_images WHERE owner_id=?').all(owner);
    const posts = this.db.prepare(`SELECT p.* FROM posts p
      WHERE p.owner_id=? AND ${visiblePost} ORDER BY p.created_at DESC, p.id DESC LIMIT 50`)
      .all(owner).map(row => this.present(row, viewerId));
    const { count: postCount } = this.db.prepare(`SELECT count(*) AS count FROM posts p
      WHERE p.owner_id=? AND ${visiblePost}`).get(owner);
    return {
      name: shop?.name || fallback?.shop_name || '',
      location: this.db.prepare('SELECT latitude, longitude FROM shop_locations WHERE owner_id=?').get(owner) ?? null,
      category: shop?.category ?? fallback?.category ?? '',
      area: shop?.area || '',
      description: description?.description || '',
      avatarUrl: images.find(image=>image.kind==='avatar') ? mediaUrl(images.find(image=>image.kind==='avatar').id) : null,
      bannerUrl: images.find(image=>image.kind==='banner') ? mediaUrl(images.find(image=>image.kind==='banner').id) : null,
      postCount,
      ...this.followStats(owner, viewerId),
      posts,
    };
  }
  saveShopProfile(owner, {name, area, category, description, location, images = {}}) {
    this.db.exec('BEGIN IMMEDIATE');
    try {
      const existing = this.db.prepare('SELECT status, deleted_at FROM managed_shops WHERE owner_id=?').get(owner);
      if (existing && (existing.status !== 'Active' || existing.deleted_at != null)) {
        throw Object.assign(new Error('This shop is not active. Contact support.'), {status:403});
      }
      this.db.prepare(`INSERT INTO managed_shops(id,owner_id,name,area,category,created_at)
        VALUES(?,?,?,?,?,?) ON CONFLICT(owner_id) DO UPDATE SET
        name=excluded.name,area=excluded.area,category=excluded.category`)
        .run(randomUUID(), owner, name, area, category, Date.now());
      this.db.prepare(`INSERT INTO shop_descriptions VALUES(?,?)
        ON CONFLICT(owner_id) DO UPDATE SET description=excluded.description`).run(owner, description);
      for (const [kind, image] of Object.entries(images)) {
        this.db.prepare(`INSERT INTO shop_images VALUES(?,?,?,?,?)
          ON CONFLICT(owner_id,kind) DO UPDATE SET id=excluded.id,mime=excluded.mime,bytes=excluded.bytes`)
          .run(randomUUID(), owner, kind, image.mime, image.bytes);
      }
      if (location) {
        this.db.prepare(`INSERT INTO shop_locations VALUES(?,?,?)
          ON CONFLICT(owner_id) DO UPDATE SET latitude=excluded.latitude,longitude=excluded.longitude`)
          .run(owner, location.latitude, location.longitude);
      } else if (location === null) {
        this.db.prepare('DELETE FROM shop_locations WHERE owner_id=?').run(owner);
      }
      this.db.exec('COMMIT');
    } catch (error) {
      this.db.exec('ROLLBACK');
      throw error;
    }
    return this.shopProfile(owner, owner);
  }
  followStats(owner, viewerId) {
    return {
      followers: this.db.prepare('SELECT count(*) AS count FROM shop_follows WHERE shop_owner_id=?').get(owner).count,
      followingCount: this.db.prepare('SELECT count(*) AS count FROM shop_follows WHERE follower_id=?').get(owner).count,
      following: !!this.db.prepare('SELECT 1 FROM shop_follows WHERE follower_id=? AND shop_owner_id=?').get(viewerId, owner),
      ownShop: owner === viewerId,
    };
  }
  setShopFollow(postId, viewerId, following) {
    const post = this.db.prepare(`SELECT p.owner_id FROM posts p WHERE p.id=? AND ${visiblePost}`).get(postId);
    if (!post) return null;
    if (post.owner_id === viewerId) throw Object.assign(new Error('You cannot follow your own shop.'), {status:403});
    const sql = following
      ? 'INSERT OR IGNORE INTO shop_follows(follower_id,shop_owner_id) VALUES(?,?)'
      : 'DELETE FROM shop_follows WHERE follower_id=? AND shop_owner_id=?';
    this.db.prepare(sql).run(viewerId, post.owner_id);
    return this.followStats(post.owner_id, viewerId);
  }
  existing(owner,key) { return this.present(this.db.prepare('SELECT * FROM posts WHERE owner_id=? AND request_id=?').get(owner,key)); }
  list(limit=50, viewerId) { return this.db.prepare(`SELECT p.* FROM posts p WHERE ${visiblePost} ORDER BY p.created_at DESC,p.id DESC LIMIT ?`).all(limit).map(r=>this.present(r,viewerId)); }
  create(owner,data,files) {
    assertAccountAllowed(this.db,owner);
    if(this.db.prepare("SELECT 1 FROM managed_shops WHERE owner_id=? AND (status!='Active' OR deleted_at IS NOT NULL)").get(owner))throw Object.assign(new Error('This shop is not active. Contact support.'),{status:403});
    const old=this.existing(owner,data.requestId);
    if(old)return old;
    const id=randomUUID();
    this.db.exec('BEGIN IMMEDIATE');
    try {
      this.db.prepare('INSERT INTO posts VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)').run(id,owner,data.requestId,data.shop,data.title,data.category,data.price,data.details,+data.showPrice,+data.showPeriod,data.startDate,data.endDate,Date.now());
      this.db.prepare(`INSERT INTO managed_shops(id,owner_id,name,category,created_at)
        VALUES(?,?,?,?,?) ON CONFLICT(owner_id) DO NOTHING`)
        .run(randomUUID(), owner, data.shop, data.category, Date.now());
      const insert=this.db.prepare('INSERT INTO post_media VALUES (?,?,?,?,?,?,?)');
      files.forEach((file,index)=>insert.run(randomUUID(),id,file.kind,index,file.mime,file.name,file.bytes));
      this.db.prepare("INSERT INTO push_offer_queue(post_id,token) SELECT ?,token FROM push_devices WHERE role='customer' AND user_id!=? AND updated_at>?").run(id,owner,Date.now()-90*86400000);
      this.db.exec('COMMIT');
    } catch(error) { this.db.exec('ROLLBACK'); throw error; }
    return this.get(id,owner);
  }
  media(id) {
    return this.db.prepare(`SELECT m.mime,m.bytes FROM post_media m JOIN posts p ON p.id=m.post_id WHERE m.id=? AND ${visiblePost}`).get(id)
      ?? this.db.prepare(`SELECT i.mime,i.bytes FROM shop_images i
        JOIN managed_shops s ON s.owner_id=i.owner_id
        WHERE i.id=? AND s.status='Active' AND s.deleted_at IS NULL
        AND NOT EXISTS (SELECT 1 FROM account_controls c WHERE c.user_id=i.owner_id AND (c.status!='Active' OR c.deleted_at IS NOT NULL))`).get(id);
  }
  close() { this.db.close(); }
}
