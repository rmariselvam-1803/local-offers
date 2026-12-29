(() => {
  'use strict';

  function sb() {
    return window.localOffersSupabase;
  }

  async function currentAccount() {
    const raw = await window.localOffersAuth.session();
    if (raw === 'null') throw new Error('Sign in to manage your subscription.');
    return JSON.parse(raw);
  }

  function formatState(role, row) {
    const now = Date.now();
    const startsAt = row?.starts_at ? Date.parse(row.starts_at) : null;
    const expiresAt = row?.expires_at ? Date.parse(row.expires_at) : null;
    const active = row?.status === 'active' && expiresAt != null && expiresAt > now;
    return {
      role,
      mode: 'free',
      plan: role === 'owner' ? 'Business Plan' : 'Standard Plan',
      active,
      trial: !!row?.is_trial,
      startsAt,
      expiresAt,
      trialAvailable: role === 'customer' && !row,
      amount: 0,
      renewalAmount: 0,
      currency: 'INR',
      automaticRenewal: false,
      configured: true,
      history: row
        ? [
            {
              id: `${row.user_id}:${row.role}`,
              amount: 0,
              status: active ? 'paid' : row.status,
              createdAt: startsAt,
              expiresAt,
            },
          ]
        : [],
    };
  }

  async function status() {
    const account = await currentAccount();
    const rows = await sb().request(
      `/rest/v1/subscriptions?user_id=eq.${encodeURIComponent(account.user.id)}&role=eq.${encodeURIComponent(account.role)}`
    );
    return formatState(account.role, rows?.[0] || null);
  }

  async function checkout() {
    const account = await currentAccount();
    const current = await status();
    if (current.active) return JSON.stringify(current);
    const now = new Date();
    const expires = new Date(now);
    if (account.role === 'customer') {
      expires.setUTCMonth(expires.getUTCMonth() + 2);
    } else {
      expires.setUTCFullYear(expires.getUTCFullYear() + 1);
    }
    await sb().request('/rest/v1/subscriptions', {
      method: 'POST',
      headers: { Prefer: 'resolution=merge-duplicates' },
      body: {
        user_id: account.user.id,
        role: account.role,
        plan: account.role === 'owner' ? 'Business Plan (Free)' : 'Standard Plan (Free)',
        status: 'active',
        is_trial: account.role === 'customer' && current.trialAvailable,
        starts_at: now.toISOString(),
        expires_at: expires.toISOString(),
      },
    });
    return JSON.stringify(await status());
  }

  window.localOffersBilling = Object.freeze({
    status: async () => JSON.stringify(await status()),
    checkout,
    check: async () => JSON.stringify(await status()),
  });
})();
