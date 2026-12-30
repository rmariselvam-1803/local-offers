(() => {
  'use strict';

  const FIREBASE_CONFIG = {
    apiKey: 'AIzaSyDD5OiYqdFFPXujj9ad1eN1fFINvn6zyAU',
    authDomain: 'local-offers-shop-26.firebaseapp.com',
    projectId: 'local-offers-shop-26',
    storageBucket: 'local-offers-shop-26.firebasestorage.app',
    messagingSenderId: '630078443829',
    appId: '1:619509250846:web:319b5536a123f894b6670f',
  };

  let firebaseAuthModPromise = null;

  async function getFirebaseAuth() {
    if (!firebaseAuthModPromise) {
      firebaseAuthModPromise = (async () => {
        const [appMod, authMod] = await Promise.all([
          import('https://www.gstatic.com/firebasejs/11.10.0/firebase-app.js'),
          import('https://www.gstatic.com/firebasejs/11.10.0/firebase-auth.js'),
        ]);
        const app =
          appMod.getApps().find((a) => a.name === 'local-offers-auth') ||
          appMod.initializeApp(FIREBASE_CONFIG, 'local-offers-auth');
        const auth = authMod.getAuth(app);
        return { auth, authMod };
      })();
    }
    return firebaseAuthModPromise;
  }

  async function exchangeFirebaseToken(idToken, role) {
    const sb = window.localOffersSupabase;
    const data = await sb.request('/functions/v1/google-auth', {
      method: 'POST',
      auth: false,
      body: { idToken, role },
    });
    if (!data?.session?.access_token) {
      throw new Error(data?.error || 'Google sign-in failed. Please try again.');
    }
    sb.saveSession(data.session, data.role);
    return JSON.stringify({ user: data.user, role: data.role });
  }

  window.localOffersAuth = {
    async session() {
      const sb = window.localOffersSupabase;
      try {
        const pendingRole = localStorage.getItem(sb.pendingRoleKey);
        if (pendingRole) {
          const { auth, authMod } = await getFirebaseAuth();
          const res = await authMod.getRedirectResult(auth);
          localStorage.removeItem(sb.pendingRoleKey);
          if (res?.user) {
            const idToken = await res.user.getIdToken();
            return await exchangeFirebaseToken(idToken, pendingRole);
          }
        }
      } catch {
        try {
          localStorage.removeItem(sb.pendingRoleKey);
        } catch {}
      }

      const token = await sb.ensureToken();
      const role = sb.readRole();
      if (!token || !role) return 'null';
      try {
        const authUser = await sb.request('/auth/v1/user');
        if (!authUser?.id) return 'null';
        const rows = await sb.request(
          `/rest/v1/profiles?id=eq.${encodeURIComponent(authUser.id)}&select=id,name,email,phone,avatar_url,provider,status,deleted_at`
        );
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
      if (this.pending) {
        throw new Error('Google Sign-In is already open. Complete or close that window first.');
      }
      this.pending = true;
      const sb = window.localOffersSupabase;
      try {
        const { auth, authMod } = await getFirebaseAuth();
        const provider = new authMod.GoogleAuthProvider();
        provider.setCustomParameters({ prompt: 'select_account' });
        try {
          const result = await authMod.signInWithPopup(auth, provider);
          const idToken = await result.user.getIdToken();
          return await exchangeFirebaseToken(idToken, role);
        } catch (err) {
          const code = err?.code || '';
          if (code === 'auth/popup-blocked') {
            localStorage.setItem(sb.pendingRoleKey, role);
            await authMod.signInWithRedirect(auth, provider);
            return new Promise(() => {});
          }
          if (code === 'auth/popup-closed-by-user' || code === 'auth/cancelled-popup-request') {
            throw new Error('Google Sign-In was cancelled.');
          }
          throw new Error(err?.message || 'Google Sign-In failed. Please try again.');
        }
      } finally {
        this.pending = false;
      }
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
      try {
        if (firebaseAuthModPromise) {
          const { auth, authMod } = await firebaseAuthModPromise;
          await authMod.signOut(auth);
        }
      } catch {}
      sb.saveSession(null, null);
    },
  };
})();
