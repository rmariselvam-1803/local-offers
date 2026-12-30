import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const FIREBASE_PROJECT_ID = "local-offers-shop-26";
const JWKS_URL = "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-local-offers",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};

function reply(status: number, body: unknown) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json", "Cache-Control": "no-store" },
  });
}

function base64UrlToBytes(str: string): Uint8Array {
  const pad = str.length % 4 === 0 ? "" : "=".repeat(4 - (str.length % 4));
  const b64 = (str + pad).replaceAll("-", "+").replaceAll("_", "/");
  const bin = atob(b64);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

async function verifyFirebaseIdToken(idToken: string) {
  const parts = idToken.split(".");
  if (parts.length !== 3) throw new Error("Invalid token format.");
  const header = JSON.parse(new TextDecoder().decode(base64UrlToBytes(parts[0])));
  const payload = JSON.parse(new TextDecoder().decode(base64UrlToBytes(parts[1])));
  if (header.alg !== "RS256" || typeof header.kid !== "string") {
    throw new Error("Unsupported token algorithm.");
  }

  const jwksRes = await fetch(JWKS_URL);
  if (!jwksRes.ok) throw new Error("Could not load Google verification keys.");
  const jwks = (await jwksRes.json()) as { keys?: Array<JsonWebKey & { kid?: string }> };
  const jwk = (jwks.keys ?? []).find((k) => k.kid === header.kid);
  if (!jwk) throw new Error("Signing key not found.");

  const cryptoKey = await crypto.subtle.importKey(
    "jwk",
    jwk,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["verify"],
  );
  const sigBytes = base64UrlToBytes(parts[2]);
  const dataBytes = new TextEncoder().encode(parts[0] + "." + parts[1]);
  const valid = await crypto.subtle.verify("RSASSA-PKCS1-v1_5", cryptoKey, sigBytes, dataBytes);
  if (!valid) throw new Error("Invalid Google sign-in signature.");

  const now = Math.floor(Date.now() / 1000);
  if (payload.aud !== FIREBASE_PROJECT_ID) throw new Error("Invalid token audience.");
  if (payload.iss !== "https://securetoken.google.com/" + FIREBASE_PROJECT_ID) {
    throw new Error("Invalid token issuer.");
  }
  if (typeof payload.exp !== "number" || payload.exp <= now) throw new Error("Sign-in token expired.");
  if (typeof payload.sub !== "string" || !payload.sub) throw new Error("Missing Google subject.");
  if (typeof payload.email !== "string" || !payload.email || payload.email_verified !== true) {
    throw new Error("A verified Google email is required.");
  }
  return payload as {
    sub: string;
    email: string;
    name?: string;
    picture?: string;
  };
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method === "GET") return reply(200, { ok: true, provider: "firebase-google" });
  if (req.method !== "POST") return reply(405, { error: "Method not allowed." });

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return reply(400, { error: "Invalid request." });
  }

  const idToken = typeof body.idToken === "string" ? body.idToken : "";
  const role = typeof body.role === "string" ? body.role : "";
  if (!idToken || !["customer", "owner"].includes(role)) {
    return reply(400, { error: "Invalid Google sign-in request." });
  }

  let claims: { sub: string; email: string; name?: string; picture?: string };
  try {
    claims = await verifyFirebaseIdToken(idToken);
  } catch (err) {
    return reply(401, { error: (err as Error).message || "Google sign-in verification failed." });
  }

  const url = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;

  const admin = createClient(url, serviceKey, { auth: { autoRefreshToken: false, persistSession: false } });
  const authClient = createClient(url, anonKey, { auth: { autoRefreshToken: false, persistSession: false } });

  const email = claims.email.toLowerCase();
  const displayName = claims.name || email.split("@")[0] || "Local Offers User";
  const avatarUrl = claims.picture || "";

  let { data: prof } = await admin
    .from("profiles")
    .select("id, name, email, phone, avatar_url, status, deleted_at")
    .eq("email", email)
    .maybeSingle();

  if (!prof) {
    const { data: created, error: createErr } = await admin.auth.admin.createUser({
      email,
      email_confirm: true,
      app_metadata: { provider: "google" },
      user_metadata: { full_name: displayName, name: displayName, avatar_url: avatarUrl },
    });
    let userId = created?.user?.id;
    if (createErr || !userId) {
      // If auth.users already exists without a profile row, resolve via magiclink
      const { data: linkProbe, error: probeErr } = await admin.auth.admin.generateLink({ type: "magiclink", email });
      if (probeErr || !linkProbe?.user?.id) {
        return reply(500, { error: createErr?.message || "Could not create Google account." });
      }
      userId = linkProbe.user.id;
    }
    await admin.from("profiles").upsert({
      id: userId,
      name: displayName,
      email,
      avatar_url: avatarUrl,
      provider: "google",
      status: "Active",
    });
    const reloaded = await admin
      .from("profiles")
      .select("id, name, email, phone, avatar_url, status, deleted_at")
      .eq("id", userId)
      .single();
    prof = reloaded.data;
  }

  if (!prof || prof.status !== "Active" || prof.deleted_at !== null) {
    return reply(403, { error: "This account is inactive. Contact support." });
  }

  await admin
    .from("profiles")
    .update({ name: displayName, avatar_url: avatarUrl, updated_at: new Date().toISOString() })
    .eq("id", prof.id);
  await admin.from("user_roles").upsert({ user_id: prof.id, role });

  const { data: linkData, error: linkErr } = await admin.auth.admin.generateLink({
    type: "magiclink",
    email,
  });
  if (linkErr || !linkData?.properties?.hashed_token) {
    return reply(500, { error: "Could not start Google session. Please try again." });
  }

  const { data: verified, error: verifyErr } = await authClient.auth.verifyOtp({
    token_hash: linkData.properties.hashed_token,
    type: "email",
  });
  if (verifyErr || !verified.session) {
    return reply(500, { error: "Could not verify Google session. Please try again." });
  }

  return reply(200, {
    session: {
      access_token: verified.session.access_token,
      refresh_token: verified.session.refresh_token,
      expires_at: verified.session.expires_at,
    },
    user: {
      id: prof.id,
      name: displayName,
      email,
      picture: avatarUrl,
      phone: prof.phone || "",
      phoneVerified: false,
      provider: "google",
      passwordSet: true,
    },
    role,
  });
});
