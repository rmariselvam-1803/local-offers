(() => {
  'use strict';
  const SUPABASE_URL = 'https://ooythqzreyosvfzwanfp.supabase.co';
  const SUPABASE_KEY = 'sb_publishable_8njBzWSe_Pw4mTlZ_MO2tw_jI0MOZ_E';
  const SESSION_KEY = 'local-offers.supabase.session';
  const ROLE_KEY = 'local-offers.supabase.role';
  const PENDING_ROLE_KEY = 'local-offers.supabase.pending_role';

  function readSession() {
    try {
      const raw = localStorage.getItem(SESSION_KEY);
      return raw ? JSON.parse(raw) : null;
    } catch {
      return null;
    }
  }

  function saveSession(session, role) {
    try {
      if (session) localStorage.setItem(SESSION_KEY, JSON.stringify(session));
      else localStorage.removeItem(SESSION_KEY);
      if (role) localStorage.setItem(ROLE_KEY, role);
      else if (!session) localStorage.removeItem(ROLE_KEY);
    } catch {}
  }

  function readRole() {
    try {
      return localStorage.getItem(ROLE_KEY);
    } catch {
      return null;
    }
  }

  // Capture Supabase OAuth redirect tokens from URL hash (#access_token=...&refresh_token=...)
  (function captureOAuthRedirect() {
    try {
      const hash = window.location.hash;
      if (!hash || !hash.includes('access_token=')) return;
      const params = new URLSearchParams(hash.slice(1));
      const access_token = params.get('access_token');
      const refresh_token = params.get('refresh_token');
      const expires_in = Number(params.get('expires_in') || '3600');
      if (!access_token) return;
      const pendingRole = localStorage.getItem(PENDING_ROLE_KEY) || readRole() || 'customer';
      localStorage.removeItem(PENDING_ROLE_KEY);
      saveSession(
        {
          access_token,
          refresh_token: refresh_token || '',
          expires_at: Math.floor(Date.now() / 1000) + expires_in,
        },
        ['customer', 'owner'].includes(pendingRole) ? pendingRole : 'customer'
      );
      history.replaceState(null, '', window.location.pathname + window.location.search);
    } catch {}
  })();

  async function ensureToken() {
    const sess = readSession();
    if (!sess?.access_token) return null;
    const nowSec = Math.floor(Date.now() / 1000);
    if (sess.expires_at && sess.expires_at - 60 > nowSec) {
      return sess.access_token;
    }
    if (!sess.refresh_token) return sess.access_token;
    try {
      const res = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=refresh_token`, {
        method: 'POST',
        headers: { apikey: SUPABASE_KEY, 'Content-Type': 'application/json' },
        body: JSON.stringify({ refresh_token: sess.refresh_token }),
      });
      if (!res.ok) {
        saveSession(null, null);
        return null;
      }
      const next = await res.json();
      saveSession(
        {
          access_token: next.access_token,
          refresh_token: next.refresh_token,
          expires_at: next.expires_at,
        },
        readRole()
      );
      return next.access_token;
    } catch {
      return sess.access_token;
    }
  }

  async function request(path, options = {}) {
    const token = options.auth === false ? null : await ensureToken();
    const headers = {
      apikey: SUPABASE_KEY,
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...options.headers,
    };
    let body = options.body;
    if (body && !(body instanceof FormData) && !(body instanceof Blob) && typeof body !== 'string') {
      headers['Content-Type'] = 'application/json';
      body = JSON.stringify(body);
    }
    const res = await fetch(`${SUPABASE_URL}${path}`, {
      method: options.method || 'GET',
      headers,
      body,
      cache: 'no-store',
    });
    const text = await res.text();
    let data = null;
    try {
      data = text ? JSON.parse(text) : null;
    } catch {
      data = text;
    }
    if (!res.ok) {
      const message = (data && (data.error_description || data.error || data.message)) || `Request failed (${res.status})`;
      const err = new Error(message);
      err.status = res.status;
      err.data = data;
      throw err;
    }
    return data;
  }

  function publicUrl(bucket, path) {
    if (!path) return null;
    return `${SUPABASE_URL}/storage/v1/object/public/${bucket}/${path}`;
  }

  async function upload(bucket, path, fileOrBlob, contentType) {
    const token = await ensureToken();
    if (!token) throw new Error('Sign in required.');
    const res = await fetch(`${SUPABASE_URL}/storage/v1/object/${bucket}/${path}`, {
      method: 'POST',
      headers: {
        apikey: SUPABASE_KEY,
        Authorization: `Bearer ${token}`,
        'Content-Type': contentType || fileOrBlob.type || 'application/octet-stream',
        'x-upsert': 'true',
      },
      body: fileOrBlob,
    });
    if (!res.ok) {
      let msg = 'Could not upload file.';
      try {
        const j = await res.json();
        msg = j.error || j.message || msg;
      } catch {}
      throw new Error(msg);
    }
    return publicUrl(bucket, path);
  }

  window.localOffersSupabase = Object.freeze({
    url: SUPABASE_URL,
    key: SUPABASE_KEY,
    pendingRoleKey: PENDING_ROLE_KEY,
    readSession,
    saveSession,
    readRole,
    ensureToken,
    request,
    publicUrl,
    upload,
  });
})();
