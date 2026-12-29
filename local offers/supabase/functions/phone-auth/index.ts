import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-local-offers",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};

function json(status: number, body: unknown) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json", "Cache-Control": "no-store" },
  });
}

function syntheticEmail(phone: string) {
  return `${phone}@phone.localoffers.app`;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method === "GET") {
    return json(200, { ok: true, provider: "supabase" });
  }
  if (req.method !== "POST") {
    return json(405, { error: "Method not allowed." });
  }

  let body: { phone?: unknown; password?: unknown; role?: unknown };
  try {
    body = await req.json();
  } catch {
    return json(400, { error: "Enter a valid 10-digit mobile number." });
  }

  const phone = typeof body.phone === "string" ? body.phone.trim() : "";
  const password = typeof body.password === "string" ? body.password : "";
  const role = typeof body.role === "string" ? body.role : "";

  if (!/^\d{10}$/.test(phone) || !["customer", "owner"].includes(role)) {
    return json(400, { error: "Enter exactly 10 digits and select a valid account type." });
  }
  if (password.length < 8 || password.length > 128) {
    return json(400, { error: "Use a password with 8 to 128 characters." });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;

  const admin = createClient(supabaseUrl, serviceKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const authClient = createClient(supabaseUrl, anonKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  // Check lockout
  const { data: lockout } = await admin
    .from("phone_lockouts")
    .select("failed_attempts, locked_until")
    .eq("phone", phone)
    .maybeSingle();

  if (lockout?.locked_until && new Date(lockout.locked_until).getTime() > Date.now()) {
    return json(429, { error: "Too many incorrect passwords. Try again in 15 minutes." });
  }

  const { data: existingProfile } = await admin
    .from("profiles")
    .select("id, name, email, phone, avatar_url, status, deleted_at")
    .eq("phone", phone)
    .maybeSingle();

  const email = syntheticEmail(phone);

  if (!existingProfile) {
    // Register new phone user without SMS OTP
    const { data: created, error: createErr } = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      app_metadata: { provider: "phone" },
      user_metadata: { phone, name: "Local Offers User" },
    });
    if (createErr || !created.user) {
      return json(500, { error: createErr?.message || "Could not create account. Please try again." });
    }

    const userId = created.user.id;
    await admin.from("profiles").upsert({
      id: userId,
      name: "Local Offers User",
      email: "",
      phone,
      provider: "phone",
      status: "Active",
    });
    await admin.from("user_roles").upsert({ user_id: userId, role });

    const { data: signedIn, error: signInErr } = await authClient.auth.signInWithPassword({
      email,
      password,
    });
    if (signInErr || !signedIn.session) {
      return json(500, { error: "Account created, but sign-in failed. Please try again." });
    }

    return json(200, {
      session: {
        access_token: signedIn.session.access_token,
        refresh_token: signedIn.session.refresh_token,
        expires_at: signedIn.session.expires_at,
      },
      user: {
        id: userId,
        name: "Local Offers User",
        email: "",
        picture: "",
        phone,
        phoneVerified: false,
        provider: "phone",
        passwordSet: true,
      },
      role,
    });
  }

  if (existingProfile.status !== "Active" || existingProfile.deleted_at !== null) {
    return json(403, { error: "This account is inactive. Contact support." });
  }

  const { data: signedIn, error: signInErr } = await authClient.auth.signInWithPassword({
    email,
    password,
  });

  if (signInErr || !signedIn.session) {
    const attempts = (lockout?.failed_attempts ?? 0) + 1;
    const lockedUntil = attempts >= 5 ? new Date(Date.now() + 15 * 60 * 1000).toISOString() : null;
    await admin.from("phone_lockouts").upsert({
      phone,
      failed_attempts: attempts,
      locked_until: lockedUntil,
    });
    return json(401, { error: "Mobile number or password is incorrect." });
  }

  // Clear lockout and record role
  await admin.from("phone_lockouts").delete().eq("phone", phone);
  await admin.from("user_roles").upsert({ user_id: existingProfile.id, role });

  return json(200, {
    session: {
      access_token: signedIn.session.access_token,
      refresh_token: signedIn.session.refresh_token,
      expires_at: signedIn.session.expires_at,
    },
    user: {
      id: existingProfile.id,
      name: existingProfile.name,
      email: existingProfile.email,
      picture: existingProfile.avatar_url,
      phone: existingProfile.phone,
      phoneVerified: false,
      provider: "phone",
      passwordSet: true,
    },
    role,
  });
});
