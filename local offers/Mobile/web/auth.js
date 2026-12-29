window.localOffersAuth = {
  async session() {
    const sb = window.localOffersSupabase;
    const token = await sb.ensureToken();
    const role = sb.readRole();
    if (!token || !role) return 'null';
    try {
      const authUser = await sb.request('/auth/v1/user');
      if (!authUser?.id) return 'null';
      const rows = await sb.request(`/rest/v1/profiles?id=eq.${encodeURIComponent(authUser.id)}&select=id,name,email,phone,avatar_url,provider,status,deleted_at`);
      const prof = rows?.[0];
      if (!prof || prof.status !== 'Active' || prof.deleted_at !== null) {
        sb.saveSession(null, null);
        return 'null';
      }
      return JSON.stringify({
        user: {
          id: prof.id,
          name: prof.name || 'Local Offers User',
          email: prof.email || '',
          picture: prof.avatar_url || '',
          phone: prof.phone || '',
          phoneVerified: false,
          provider: prof.provider || 'phone',
          passwordSet: true,
        },
        role,
      });
    } catch (err) {
      if (err?.status === 401 || err?.status === 403) {
        sb.saveSession(null, null);
        return 'null';
      }
      throw new Error('Could not check your session.');
    }
  },
  async login(role) {
    const sb = window.localOffersSupabase;
    const settings = await sb.request('/auth/v1/settings', { auth: false });
    if (!settings?.external?.google) {
      throw new Error('Google Sign-In is not enabled yet. Please use Mobile Number login or enable Google in Supabase Auth.');
    }
    const redirectTo = window.location.origin + '/';
    const authUrl = `${sb.url}/auth/v1/authorize?provider=google&redirect_to=${encodeURIComponent(redirectTo)}`;
    window.location.assign(authUrl);
    return new Promise(() => {});
  },
  async phoneLogin(role, phone, password) {
    if (this.pending) throw new Error('Another sign-in is in progress. Please finish it first.');
    if (!/^\d{10}$/.test(phone)) throw new Error('Enter exactly 10 digits.');
    if (typeof password !== 'string' || password.length < 8 || password.length > 128) {
      throw new Error('Use a password with 8 to 128 characters.');
    }
    this.pending = true;
    try {
      const sb = window.localOffersSupabase;
      const data = await sb.request('/functions/v1/phone-auth', {
        method: 'POST',
        auth: false,
        body: { role, phone, password },
      });
      if (!data?.session?.access_token) {
        throw new Error(data?.error || 'Could not continue. Please try again.');
      }
      sb.saveSession(data.session, data.role);
      return JSON.stringify({ user: data.user, role: data.role });
    } finally {
      this.pending = false;
    }
  },
  async logout() {
    const sb = window.localOffersSupabase;
    try {
      await sb.request('/auth/v1/logout', { method: 'POST' });
    } catch {}
    sb.saveSession(null, null);
  },
};
