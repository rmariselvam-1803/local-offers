import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient, type SupabaseClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-local-offers, x-admin-token",
  "Access-Control-Allow-Methods": "GET, POST, PATCH, DELETE, OPTIONS",
};

function json(status: number, body: unknown) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json", "Cache-Control": "no-store" },
  });
}

function fail(status: number, message: string): Error & { status: number } {
  return Object.assign(new Error(message), { status });
}

function toHex(buf: ArrayBuffer | Uint8Array): string {
  const bytes = buf instanceof Uint8Array ? buf : new Uint8Array(buf);
  return Array.from(bytes, (b) => b.toString(16).padStart(2, "0")).join("");
}

function fromHex(hex: string): Uint8Array {
  const out = new Uint8Array(hex.length / 2);
  for (let i = 0; i < out.length; i++) out[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  return out;
}

function timingSafeEqual(a: Uint8Array, b: Uint8Array): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a[i] ^ b[i];
  return diff === 0;
}

async function sha256Hex(value: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value));
  return toHex(digest);
}

async function hashPassword(password: string): Promise<string> {
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(password), "PBKDF2", false, ["deriveBits"]);
  const bits = await crypto.subtle.deriveBits({ name: "PBKDF2", salt, iterations: 100000, hash: "SHA-256" }, key, 256);
  return `pbkdf2$${toHex(salt)}$${toHex(bits)}`;
}

async function verifyPassword(password: string, stored: string): Promise<boolean> {
  const parts = stored.split("$");
  if (parts.length !== 3 || parts[0] !== "pbkdf2") return false;
  const salt = fromHex(parts[1]);
  const expected = fromHex(parts[2]);
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(password), "PBKDF2", false, ["deriveBits"]);
  const bits = await crypto.subtle.deriveBits({ name: "PBKDF2", salt, iterations: 100000, hash: "SHA-256" }, key, 256);
  return timingSafeEqual(new Uint8Array(bits), expected);
}

function randomToken(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(32));
  return btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll("/", "_").replaceAll("=", "");
}

function mediaPublicUrl(supabaseUrl: string, bucket: string, path: string | null): string | null {
  if (!path) return null;
  return `${supabaseUrl}/storage/v1/object/public/${bucket}/${path}`;
}

async function audit(db: SupabaseClient, adminId: string, action: string, entity: string, entityId: string) {
  await db.from("admin_audit").insert({ admin_id: adminId, action, entity, entity_id: entityId });
}

function validateRecord(kind: string, value: Record<string, unknown>, partial = false) {
  const spec: Record<string, number> =
    kind === "shops"
      ? { name: 100, area: 100, category: 80, status: 20, ownerId: 100 }
      : kind === "offers"
      ? { name: 500, description: 2000, end: 10, status: 20, shopId: 100 }
      : { name: 100, area: 100, status: 20 };

  for (const k of Object.keys(value)) {
    if (!Object.hasOwn(spec, k)) throw fail(400, "Unexpected field.");
  }
  const out: Record<string, string> = {};
  for (const [k, v] of Object.entries(value)) {
    if (typeof v !== "string" || v.length > spec[k]) throw fail(400, `Enter valid ${k}.`);
    out[k] = v.trim();
    if (["name", "category", "ownerId", "shopId"].includes(k) && !out[k]) throw fail(400, `Enter ${k}.`);
  }
  if (partial && "ownerId" in out) throw fail(400, "The shop owner identity cannot be changed.");
  if (!partial) {
    const reqFields = kind === "shops" ? ["name", "category", "status", "ownerId"] : ["name"];
    for (const k of reqFields) if (!out[k]) throw fail(400, `Enter ${k}.`);
  }
  const statuses = kind === "shops" ? ["Active", "Pending", "Inactive"] : kind === "offers" ? ["Active", "Expired"] : ["Active", "Inactive"];
  if (out.status && !statuses.includes(out.status)) throw fail(400, "Invalid status.");
  if ("end" in out && (!/^\d{4}-\d{2}-\d{2}$/.test(out.end) || Number.isNaN(Date.parse(out.end)))) {
    throw fail(400, "Enter a valid end date.");
  }
  if (!Object.keys(out).length) throw fail(400, "Enter at least one change.");
  return out;
}

async function buildWorkspaceData(db: SupabaseClient, supabaseUrl: string, admin: { id: string; username: string }, days: number) {
  const [shopsRes, postsRes, mediaRes, profilesRes, rolesRes, subsRes, auditRes, prefsRes] = await Promise.all([
    db.from("shops").select("*").order("created_at", { ascending: false }).limit(1000),
    db.from("posts").select("*").order("created_at", { ascending: false }).limit(1000),
    db.from("post_media").select("*").order("position", { ascending: true }),
    db.from("profiles").select("*").order("created_at", { ascending: false }).limit(1000),
    db.from("user_roles").select("*"),
    db.from("subscriptions").select("*"),
    db.from("admin_audit").select("action, entity, entity_id, created_at, administrators(username)").order("id", { ascending: false }).limit(50),
    db.from("admin_preferences").select("value").eq("admin_id", admin.id).maybeSingle(),
  ]);

  const profiles = profilesRes.data ?? [];
  const profileMap = new Map(profiles.map((p) => [p.id, p]));
  const allShops = shopsRes.data ?? [];
  const shopByOwner = new Map(allShops.map((s) => [s.owner_id, s]));
  const allPosts = postsRes.data ?? [];
  const mediaByPost = new Map<string, Array<{ kind: string; storage_path: string }>>();
  for (const m of mediaRes.data ?? []) {
    const list = mediaByPost.get(m.post_id) ?? [];
    list.push(m);
    mediaByPost.set(m.post_id, list);
  }
  const roles = rolesRes.data ?? [];
  const customerIds = new Set(roles.filter((r) => r.role === "customer").map((r) => r.user_id));
  const ownerIds = new Set(roles.filter((r) => r.role === "owner").map((r) => r.user_id));

  const shops = allShops.filter((s) => !s.deleted_at).map((s) => {
    const owner = profileMap.get(s.owner_id);
    const ownerPosts = allPosts.filter((p) => p.owner_id === s.owner_id && !p.deleted_at);
    const firstPhoto = ownerPosts.flatMap((p) => mediaByPost.get(p.id) ?? []).find((m) => m.kind === "photo");
    return {
      id: s.id,
      ownerId: s.owner_id,
      name: s.name,
      area: s.area,
      category: s.category,
      status: s.status,
      ownerName: owner?.name || "Owner",
      email: owner?.email || "",
      offers: ownerPosts.length,
      imageUrl: firstPhoto ? mediaPublicUrl(supabaseUrl, "post-media", firstPhoto.storage_path) : mediaPublicUrl(supabaseUrl, "shop-images", s.avatar_path),
      createdAt: new Date(s.created_at).getTime(),
      archived: !!s.deleted_at,
    };
  });

  const offers = allPosts
    .filter((p) => !p.deleted_at && !shopByOwner.get(p.owner_id)?.deleted_at)
    .map((p) => {
      const shop = shopByOwner.get(p.owner_id);
      const firstPhoto = (mediaByPost.get(p.id) ?? []).find((m) => m.kind === "photo");
      return {
        id: p.id,
        name: p.title,
        shopId: shop?.id || "",
        shop: shop?.name || p.shop_name,
        category: p.category,
        price: p.price,
        description: p.details,
        start: p.start_date,
        end: p.end_date,
        status: p.status,
        views: null,
        clicks: null,
        imageUrl: firstPhoto ? mediaPublicUrl(supabaseUrl, "post-media", firstPhoto.storage_path) : null,
        createdAt: new Date(p.created_at).getTime(),
        archived: !!p.deleted_at,
      };
    });

  const customers = profiles
    .filter((u) => customerIds.has(u.id) && !u.deleted_at)
    .map((u) => ({
      id: u.id,
      name: u.name,
      email: u.email,
      phone: u.phone || "",
      area: u.area || "",
      status: u.status,
      joined: String(u.created_at).slice(0, 10),
      createdAt: new Date(u.created_at).getTime(),
      archived: !!u.deleted_at,
      tone: "",
    }));

  const owners = profiles
    .filter((u) => ownerIds.has(u.id) && u.status === "Active" && !u.deleted_at)
    .map((u) => ({ id: u.id, name: u.name, email: u.email, phone: u.phone || "" }));

  const since = Date.now() - days * 86400000;
  const groupDaily = (items: Array<{ created_at: string }>) => {
    const map = new Map<string, number>();
    for (const item of items) {
      const ms = new Date(item.created_at).getTime();
      if (ms < since) continue;
      const day = String(item.created_at).slice(0, 10);
      map.set(day, (map.get(day) ?? 0) + 1);
    }
    return Array.from(map.entries()).sort(([a], [b]) => a.localeCompare(b)).map(([day, count]) => ({ day, count, offers: count }));
  };

  const catMap = new Map<string, number>();
  for (const o of offers) catMap.set(o.category, (catMap.get(o.category) ?? 0) + 1);

  const summary = {
    shops: shops.length,
    offers: offers.length,
    customers: customers.length,
    pending: shops.filter((s) => s.status === "Pending").length,
    activeOffers: offers.filter((o) => o.status === "Active").length,
    activeSessions: (subsRes.data ?? []).filter((s) => s.status === "active").length,
    newCustomers: customers.filter((c) => c.createdAt >= since).length,
    newOffers: offers.filter((o) => o.createdAt >= since).length,
    views: null,
    clicks: null,
    revenue: 0,
    billingMode: "free",
    days,
    daily: groupDaily(allPosts.filter((p) => !p.deleted_at)),
    customerDaily: groupDaily(profiles.filter((u) => customerIds.has(u.id))),
    shopDaily: groupDaily(allShops.filter((s) => !s.deleted_at)),
    categories: Array.from(catMap.entries()).sort((a, b) => b[1] - a[1]).map(([category, count]) => ({ category, count })),
  };

  const activity = (auditRes.data ?? []).map((a) => ({
    action: a.action,
    entity: a.entity,
    entityId: a.entity_id,
    createdAt: new Date(a.created_at).getTime(),
    username: (a.administrators as { username?: string } | null)?.username || "admin",
  }));

  const settings = prefsRes.data?.value ?? { name: "Local Offer Shop", email: "", city: "", alerts: true, digest: false };

  return { admin, shops, offers, customers, owners, settings, summary, activity, limit: 1000, truncated: false, allShops, allPosts, profiles, customerIds, mediaByPost, shopByOwner };
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const db = createClient(supabaseUrl, serviceKey, { auth: { autoRefreshToken: false, persistSession: false } });

  try {
    const url = new URL(req.url);
    const idx = url.pathname.indexOf("/admin-api");
    const route = idx >= 0 ? url.pathname.slice(idx + "/admin-api".length) || "/" : url.pathname;

    if (route === "/bootstrap" && req.method === "POST") {
      const { count } = await db.from("administrators").select("*", { count: "exact", head: true });
      if ((count ?? 0) > 0) throw fail(409, "An administrator already exists.");
      const body = await req.json();
      const username = typeof body.username === "string" ? body.username.trim() : "";
      const password = typeof body.password === "string" ? body.password : "";
      if (!/^[a-zA-Z0-9._-]{3,60}$/.test(username) || password.length < 12 || password.length > 128) {
        throw fail(400, "Use a valid username and a password with 12–128 characters.");
      }
      const password_hash = await hashPassword(password);
      await db.from("administrators").insert({ username, password_hash });
      return json(201, { ok: true, username });
    }

    if (route === "/login" && req.method === "POST") {
      const body = await req.json();
      const username = typeof body.username === "string" ? body.username.trim() : "";
      const password = typeof body.password === "string" ? body.password : "";
      if (!/^[a-zA-Z0-9._-]{3,60}$/.test(username) || password.length < 8 || password.length > 128) {
        throw fail(400, "Enter your administrator username and password.");
      }
      const { data: adminRow } = await db.from("administrators").select("*").eq("username", username).maybeSingle();
      if (adminRow?.locked_until && new Date(adminRow.locked_until).getTime() > Date.now()) {
        throw fail(429, "Too many incorrect passwords. Try again in 15 minutes.");
      }
      const ok = adminRow ? await verifyPassword(password, adminRow.password_hash) : false;
      if (!ok || !adminRow) {
        if (adminRow) {
          const attempts = adminRow.failed_attempts + 1;
          await db.from("administrators").update({
            failed_attempts: attempts,
            locked_until: attempts >= 5 ? new Date(Date.now() + 900000).toISOString() : null,
          }).eq("id", adminRow.id);
        }
        throw fail(401, "Username or password is incorrect.");
      }
      await db.from("administrators").update({ failed_attempts: 0, locked_until: null }).eq("id", adminRow.id);
      const token = randomToken();
      const token_hash = await sha256Hex(token);
      await db.from("admin_sessions").insert({
        token_hash,
        admin_id: adminRow.id,
        expires_at: new Date(Date.now() + 8 * 3600000).toISOString(),
      });
      return json(200, { admin: { id: adminRow.id, username: adminRow.username }, token });
    }

    const token = req.headers.get("x-admin-token") || "";
    if (!token) throw fail(401, "Administrator sign-in required.");
    const tokenHash = await sha256Hex(token);
    const { data: sess } = await db
      .from("admin_sessions")
      .select("admin_id, expires_at, administrators(id, username)")
      .eq("token_hash", tokenHash)
      .maybeSingle();

    if (!sess || new Date(sess.expires_at).getTime() <= Date.now() || !sess.administrators) {
      throw fail(401, "Administrator sign-in required.");
    }
    const admin = sess.administrators as { id: string; username: string };

    if (route === "/me" && req.method === "GET") return json(200, { admin });
    if (route === "/logout" && req.method === "POST") {
      await db.from("admin_sessions").delete().eq("token_hash", tokenHash);
      return json(200, { ok: true });
    }

    const days = Number(url.searchParams.get("days") || 30);
    if (![7, 30, 90].includes(days)) throw fail(400, "Select 7, 30 or 90 days.");

    if (route === "/workspace" && req.method === "GET") {
      const ws = await buildWorkspaceData(db, supabaseUrl, admin, days);
      return json(200, {
        admin: ws.admin,
        shops: ws.shops,
        offers: ws.offers,
        customers: ws.customers,
        owners: ws.owners,
        settings: ws.settings,
        summary: ws.summary,
        activity: ws.activity,
        limit: ws.limit,
        truncated: ws.truncated,
      });
    }

    if (route === "/settings") {
      if (req.method === "GET") {
        const { data } = await db.from("admin_preferences").select("value").eq("admin_id", admin.id).maybeSingle();
        return json(200, { settings: data?.value ?? { name: "Local Offer Shop", email: "", city: "", alerts: true, digest: false } });
      }
      if (req.method === "PATCH") {
        const v = await req.json();
        await db.from("admin_preferences").upsert({ admin_id: admin.id, value: v });
        await audit(db, admin.id, "update", "settings", admin.id);
        return json(200, { settings: v });
      }
    }

    if (route === "/payments" && req.method === "GET") {
      const { data: subs } = await db.from("subscriptions").select("*, profiles(name, email)").order("created_at", { ascending: false }).limit(100);
      const payments = (subs ?? []).map((s) => ({
        id: `${s.user_id}:${s.role}`,
        name: (s.profiles as { name?: string } | null)?.name || "User",
        role: s.role,
        amount: 0,
        status: s.status === "active" ? "Active" : s.status,
        orderId: s.is_trial ? "Free Trial" : "Free Plan",
        paymentId: s.plan,
        createdAt: new Date(s.created_at).getTime(),
        expiresAt: new Date(s.expires_at).getTime(),
      }));
      return json(200, { payments, mode: "free", configured: true });
    }

    if (route === "/push") {
      if (req.method === "GET") {
        const { data: history } = await db.from("notifications").select("*").order("created_at", { ascending: false }).limit(30);
        const { count } = await db.from("profiles").select("*", { count: "exact", head: true }).eq("status", "Active").is("deleted_at", null);
        return json(200, {
          configured: true,
          devices: [{ role: "in-app", count: count ?? 0 }],
          history: (history ?? []).map((h) => ({ ...h, created_at: new Date(h.created_at).getTime(), sent: count ?? 0, failed: 0 })),
        });
      }
      if (req.method === "POST") {
        const body = await req.json();
        const title = typeof body.title === "string" ? body.title.trim() : "";
        const msg = typeof body.body === "string" ? body.body.trim() : "";
        const audience = typeof body.audience === "string" ? body.audience : "";
        if (!title || !msg || !["all", "customer", "owner"].includes(audience)) {
          throw fail(400, "Enter a title, message and valid audience.");
        }
        await db.from("notifications").insert({ title, body: msg, audience });
        await audit(db, admin.id, "push", "notifications", audience);
        return json(200, { sent: 1, failed: 0 });
      }
    }

    const match = route.match(/^\/(shops|offers|customers)(?:\/([a-zA-Z0-9_-]{8,100}))?(\/restore)?$/);
    if (match) {
      const [, kind, id, restore] = match;
      if (!id && req.method === "GET") {
        const ws = await buildWorkspaceData(db, supabaseUrl, admin, days);
        const archivedParam = url.searchParams.get("archived");
        let items: Array<Record<string, unknown>> = [];
        if (archivedParam === "only") {
          if (kind === "shops") items = ws.allShops.filter((s) => s.deleted_at).map((s) => ({ id: s.id, name: s.name, status: s.status, archived: true }));
          if (kind === "offers") items = ws.allPosts.filter((p) => p.deleted_at).map((p) => ({ id: p.id, name: p.title, status: p.status, archived: true }));
          if (kind === "customers") items = ws.profiles.filter((u) => ws.customerIds.has(u.id) && u.deleted_at).map((u) => ({ id: u.id, name: u.name, status: u.status, archived: true }));
        } else {
          items = kind === "shops" ? ws.shops : kind === "offers" ? ws.offers : ws.customers;
          const shopId = url.searchParams.get("shopId");
          if (kind === "offers" && shopId) items = items.filter((o) => o.shopId === shopId);
        }
        const offset = Number(url.searchParams.get("offset") || 0);
        const limit = Number(url.searchParams.get("limit") || 50);
        return json(200, { items: items.slice(offset, offset + limit), total: items.length, limit, offset });
      }

      if (!id && kind === "shops" && req.method === "POST") {
        const input = validateRecord("shops", await req.json());
        const { data: created, error } = await db.from("shops").insert({
          owner_id: input.ownerId,
          name: input.name,
          area: input.area || "",
          category: input.category,
          status: input.status,
        }).select("id").single();
        if (error) throw fail(409, error.message);
        await audit(db, admin.id, "create", "shops", created.id);
        return json(201, { id: created.id });
      }

      if (!id && kind === "offers" && req.method === "POST") {
        const shopId = url.searchParams.get("shopId") || "";
        const { data: shop } = await db.from("shops").select("*").eq("id", shopId).maybeSingle();
        if (!shop || shop.status !== "Active" || shop.deleted_at) throw fail(400, "Select an active shop.");
        const form = await req.formData();
        const postRaw = form.get("post");
        if (typeof postRaw !== "string") throw fail(400, "Invalid post details.");
        const p = JSON.parse(postRaw);
        const { data: post, error: postErr } = await db.from("posts").insert({
          owner_id: shop.owner_id,
          request_id: p.requestId,
          shop_name: shop.name,
          title: p.title,
          category: shop.category,
          price: p.price || "",
          details: p.details || "",
          show_price: !!p.showPrice,
          show_period: p.showPeriod !== false,
          start_date: p.startDate,
          end_date: p.endDate,
          status: "Active",
        }).select("*").single();
        if (postErr || !post) throw fail(400, postErr?.message || "Could not create post.");

        const photos = form.getAll("photos").filter((f): f is File => f instanceof File && f.size > 0);
        let pos = 0;
        for (const file of photos) {
          const ext = file.type === "image/png" ? "png" : file.type === "image/webp" ? "webp" : "jpg";
          const path = `${shop.owner_id}/${post.id}/${pos}.${ext}`;
          await db.storage.from("post-media").upload(path, file, { contentType: file.type, upsert: true });
          await db.from("post_media").insert({ post_id: post.id, kind: "photo", position: pos, mime: file.type, name: file.name, storage_path: path });
          pos++;
        }
        const music = form.get("music");
        if (music instanceof File && music.size > 0) {
          const path = `${shop.owner_id}/${post.id}/music-${Date.now()}`;
          await db.storage.from("post-media").upload(path, music, { contentType: music.type || "audio/mpeg", upsert: true });
          await db.from("post_media").insert({ post_id: post.id, kind: "music", position: pos, mime: music.type || "audio/mpeg", name: music.name, storage_path: path });
        }
        await db.from("notifications").insert({ title: shop.name, body: p.title, audience: "customer", post_id: post.id });
        await audit(db, admin.id, "create", "offers", post.id);
        return json(201, { id: post.id });
      }

      if (id && restore && req.method === "POST") {
        const table = kind === "shops" ? "shops" : kind === "offers" ? "posts" : "profiles";
        await db.from(table).update({ deleted_at: null }).eq("id", id);
        await audit(db, admin.id, "restore", kind, id);
        return json(200, { ok: true });
      }

      if (id && !restore && req.method === "PATCH") {
        const input = validateRecord(kind, await req.json(), true);
        if (kind === "shops") {
          await db.from("shops").update({
            ...(input.name !== undefined ? { name: input.name } : {}),
            ...(input.area !== undefined ? { area: input.area } : {}),
            ...(input.category !== undefined ? { category: input.category } : {}),
            ...(input.status !== undefined ? { status: input.status } : {}),
          }).eq("id", id);
        } else if (kind === "offers") {
          await db.from("posts").update({
            ...(input.name !== undefined ? { title: input.name } : {}),
            ...(input.description !== undefined ? { details: input.description } : {}),
            ...(input.end !== undefined ? { end_date: input.end } : {}),
            ...(input.status !== undefined ? { status: input.status } : {}),
          }).eq("id", id);
        } else {
          await db.from("profiles").update({
            ...(input.name !== undefined ? { name: input.name } : {}),
            ...(input.area !== undefined ? { area: input.area } : {}),
            ...(input.status !== undefined ? { status: input.status } : {}),
          }).eq("id", id);
        }
        await audit(db, admin.id, "update", kind, id);
        return json(200, { ok: true });
      }

      if (id && !restore && req.method === "DELETE") {
        const table = kind === "shops" ? "shops" : kind === "offers" ? "posts" : "profiles";
        await db.from(table).update({ deleted_at: new Date().toISOString() }).eq("id", id);
        await audit(db, admin.id, "archive", kind, id);
        return json(200, { ok: true, archived: true });
      }
    }

    throw fail(404, "Administrator endpoint not found.");
  } catch (err) {
    const e = err as Error & { status?: number };
    return json(e.status || 500, { error: e.status ? e.message : "The administrator request could not be completed." });
  }
});
