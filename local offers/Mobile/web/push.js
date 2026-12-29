(() => {
  'use strict';

  function sb() {
    return window.localOffersSupabase;
  }

  async function currentAccount() {
    const raw = await window.localOffersAuth.session();
    return raw === 'null' ? null : JSON.parse(raw);
  }

  window.localOffersPush = {
    async inbox() {
      const account = await currentAccount();
      if (!account) return '[]';
      const items = await sb().request(
        `/rest/v1/notifications?audience=in.(all,${encodeURIComponent(account.role)})&order=created_at.desc&limit=50`
      );
      const reads = await sb().request(
        `/rest/v1/notification_reads?select=notification_id&user_id=eq.${encodeURIComponent(account.user.id)}&role=eq.${encodeURIComponent(account.role)}`
      );
      const readSet = new Set((reads || []).map((r) => r.notification_id));
      return JSON.stringify(
        (items || []).map((n) => ({
          id: n.id,
          postId: n.post_id,
          title: n.title,
          body: n.body,
          createdAt: n.created_at ? Date.parse(n.created_at) : 0,
          isRead: readSet.has(n.id) ? 1 : 0,
        }))
      );
    },
    async markRead(ids) {
      const account = await currentAccount();
      if (!account) return;
      const list = JSON.parse(ids);
      if (!list.length) return;
      await sb().request('/rest/v1/notification_reads', {
        method: 'POST',
        headers: { Prefer: 'resolution=ignore-duplicates' },
        body: list.map((id) => ({
          user_id: account.user.id,
          role: account.role,
          notification_id: id,
        })),
      });
    },
    async offer(id) {
      const rows = await sb().request(
        `/rest/v1/posts?id=eq.${encodeURIComponent(id)}&select=*,post_media(*)&status=eq.Active&deleted_at=is.null`
      );
      const row = rows?.[0];
      if (!row) throw Error('This offer is no longer available.');
      const formatted = await window.localOffersPosts._formatPosts([row]);
      return JSON.stringify(formatted[0]);
    },
    async bind() {},
    async enable() {
      if ('Notification' in window && Notification.permission !== 'granted') {
        const perm = await Notification.requestPermission();
        if (perm !== 'granted') {
          throw Error('Allow notifications in your browser settings to enable updates.');
        }
      }
      return 'In-app notifications enabled for this account.';
    },
    async disable() {
      return 'Notifications disabled on this device.';
    },
  };
})();
