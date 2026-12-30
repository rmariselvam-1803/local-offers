(() => {
  'use strict';

  function sb() {
    return window.localOffersSupabase;
  }

  async function currentUserId() {
    const raw = await window.localOffersAuth.session();
    if (raw === 'null') return null;
    return JSON.parse(raw).user.id;
  }

  async function requireAccount() {
    const raw = await window.localOffersAuth.session();
    if (raw === 'null') throw new Error('Sign in required.');
    return JSON.parse(raw);
  }

  async function formatPosts(rows) {
    if (!rows || !rows.length) return [];
    const viewerId = await currentUserId();
    const ownerIds = [...new Set(rows.map((r) => r.owner_id))];
    const postIds = rows.map((r) => r.id);

    const [shopsRows, followsRows, activityRows] = await Promise.all([
      sb().request(`/rest/v1/shops?select=owner_id,avatar_path,status,deleted_at&owner_id=in.(${ownerIds.map(encodeURIComponent).join(',')})`),
      viewerId
        ? sb().request(`/rest/v1/shop_follows?select=shop_owner_id&follower_id=eq.${encodeURIComponent(viewerId)}`)
        : Promise.resolve([]),
      viewerId
        ? sb().request(`/rest/v1/customer_post_activity?select=post_id,kind&user_id=eq.${encodeURIComponent(viewerId)}&post_id=in.(${postIds.map(encodeURIComponent).join(',')})`)
        : Promise.resolve([]),
    ]);

    const activeShopSet = new Set((shopsRows || []).filter((s) => s.status === 'Active' && s.deleted_at === null).map((s) => s.owner_id));
    const visibleRows = rows.filter((r) => activeShopSet.has(r.owner_id));
    const avatarByOwner = new Map((shopsRows || []).map((s) => [s.owner_id, s.avatar_path]));
    const followingSet = new Set((followsRows || []).map((f) => f.shop_owner_id));
    const likedSet = new Set((activityRows || []).filter((a) => a.kind === 'liked').map((a) => a.post_id));
    const savedSet = new Set((activityRows || []).filter((a) => a.kind === 'saved').map((a) => a.post_id));

    return visibleRows.map((row) => {
      const media = [...(row.post_media || [])].sort((a, b) => (a.position ?? 0) - (b.position ?? 0));
      const images = media
        .filter((m) => m.kind === 'photo')
        .map((m) => sb().publicUrl('post-media', m.storage_path))
        .filter(Boolean);
      const music = media.find((m) => m.kind === 'music');
      const avatarPath = avatarByOwner.get(row.owner_id);
      return {
        id: row.id,
        shopKey: row.owner_id,
        shopAvatarUrl: avatarPath ? sb().publicUrl('shop-images', avatarPath) : null,
        liked: likedSet.has(row.id),
        saved: savedSet.has(row.id),
        canDelete: viewerId === row.owner_id,
        following: followingSet.has(row.owner_id),
        shop: row.shop_name,
        title: row.title,
        category: row.category,
        price: row.price || '',
        details: row.details || '',
        showPrice: !!row.show_price,
        showPeriod: !!row.show_period,
        startDate: row.start_date,
        endDate: row.end_date,
        createdAt: row.created_at ? Date.parse(row.created_at) : 0,
        images,
        music: music
          ? { url: sb().publicUrl('post-media', music.storage_path), name: music.name, clipSeconds: 30 }
          : null,
      };
    });
  }

  async function buildShopProfile(ownerId, fallbackPost = null) {
    const viewerId = await currentUserId();
    const [shopRows, postsRows, followersRows, followingRows] = await Promise.all([
      sb().request(`/rest/v1/shops?owner_id=eq.${encodeURIComponent(ownerId)}&limit=1`),
      sb().request(`/rest/v1/posts?owner_id=eq.${encodeURIComponent(ownerId)}&select=*,post_media(*)&status=eq.Active&deleted_at=is.null&order=created_at.desc&limit=50`),
      sb().request(`/rest/v1/shop_follows?select=follower_id&shop_owner_id=eq.${encodeURIComponent(ownerId)}`),
      sb().request(`/rest/v1/shop_follows?select=shop_owner_id&follower_id=eq.${encodeURIComponent(ownerId)}`),
    ]);
    const shop = shopRows?.[0] || null;
    const formattedPosts = await formatPosts(postsRows || []);
    return {
      name: shop?.name || fallbackPost?.shop_name || '',
      location:
        shop?.latitude != null && shop?.longitude != null
          ? { latitude: shop.latitude, longitude: shop.longitude }
          : null,
      category: shop?.category || fallbackPost?.category || '',
      area: shop?.area || '',
      description: shop?.description || '',
      avatarUrl: shop?.avatar_path ? sb().publicUrl('shop-images', shop.avatar_path) : null,
      bannerUrl: shop?.banner_path ? sb().publicUrl('shop-images', shop.banner_path) : null,
      postCount: formattedPosts.length,
      followers: (followersRows || []).length,
      followingCount: (followingRows || []).length,
      following: !!viewerId && (followersRows || []).some((f) => f.follower_id === viewerId),
      ownShop: viewerId === ownerId,
      posts: formattedPosts,
    };
  }

  window.localOffersPosts = {
    _formatPosts: formatPosts,
    photos: new Map(),

    async customerRequest(path, method, photo) {
      const account = await requireAccount();
      if (account.role !== 'customer') throw new Error('Sign in as a customer.');
      const uid = account.user.id;

      if (path === 'profile' && method === 'GET') {
        const [actRows, followRows, profRows] = await Promise.all([
          sb().request(`/rest/v1/customer_post_activity?user_id=eq.${encodeURIComponent(uid)}&order=updated_at.desc`),
          sb().request(`/rest/v1/shop_follows?select=shop_owner_id&follower_id=eq.${encodeURIComponent(uid)}`),
          sb().request(`/rest/v1/profiles?select=customer_photo_path&id=eq.${encodeURIComponent(uid)}&limit=1`),
        ]);
        const postIds = [...new Set((actRows || []).map((a) => a.post_id))];
        const postRows = postIds.length
          ? await sb().request(`/rest/v1/posts?id=in.(${postIds.map(encodeURIComponent).join(',')})&select=*,post_media(*)&status=eq.Active&deleted_at=is.null`)
          : [];
        const formatted = await formatPosts(postRows || []);
        const postById = new Map(formatted.map((p) => [p.id, p]));
        const activity = { liked: [], saved: [], viewed: [] };
        for (const row of actRows || []) {
          const p = postById.get(row.post_id);
          if (p && activity[row.kind]) activity[row.kind].push(p);
        }

        const ownerIds = (followRows || []).map((f) => f.shop_owner_id);
        const shopRows = ownerIds.length
          ? await sb().request(`/rest/v1/shops?owner_id=in.(${ownerIds.map(encodeURIComponent).join(',')})&status=eq.Active&deleted_at=is.null&order=name.asc`)
          : [];
        const shops = (shopRows || []).map((s) => ({
          id: s.id,
          name: s.name,
          area: s.area,
          avatarUrl: s.avatar_path ? sb().publicUrl('shop-images', s.avatar_path) : null,
        }));
        const photoPath = profRows?.[0]?.customer_photo_path || null;
        return JSON.stringify({
          ...activity,
          shops,
          photoUrl: photoPath ? sb().publicUrl('customer-photos', photoPath) : null,
        });
      }

      if (path === 'photo' && method === 'PUT') {
        const file = photo == null ? undefined : this.photos.get(photo);
        if (!file) throw new Error('Choose the photo again.');
        const storagePath = `${uid}/avatar-${Date.now()}.jpg`;
        const url = await sb().upload('customer-photos', storagePath, file, file.type || 'image/jpeg');
        await sb().request(`/rest/v1/profiles?id=eq.${encodeURIComponent(uid)}`, {
          method: 'PATCH',
          body: { customer_photo_path: storagePath },
        });
        return JSON.stringify({ photoUrl: url });
      }

      const actMatch = path.match(/^posts\/([^/]+)\/(liked|saved|viewed)$/);
      if (actMatch) {
        const [, postId, kind] = actMatch;
        if (method === 'PUT') {
          await sb().request('/rest/v1/customer_post_activity', {
            method: 'POST',
            headers: { Prefer: 'resolution=merge-duplicates' },
            body: { user_id: uid, post_id: postId, kind, updated_at: new Date().toISOString() },
          });
        } else {
          await sb().request(
            `/rest/v1/customer_post_activity?user_id=eq.${encodeURIComponent(uid)}&post_id=eq.${encodeURIComponent(postId)}&kind=eq.${kind}`,
            { method: 'DELETE' }
          );
        }
        return JSON.stringify({ ok: true });
      }
      throw new Error('Could not update customer profile.');
    },

    currentLocation() {
      return new Promise((resolve, reject) => {
        if (!navigator.geolocation) {
          reject(new Error('Location unavailable'));
          return;
        }
        navigator.geolocation.getCurrentPosition(
          ({ coords }) => resolve(JSON.stringify({ latitude: coords.latitude, longitude: coords.longitude })),
          reject,
          { enableHighAccuracy: true, timeout: 12000, maximumAge: 0 }
        );
      });
    },

    async remove(id) {
      await requireAccount();
      await sb().request(`/rest/v1/posts?id=eq.${encodeURIComponent(id)}`, {
        method: 'PATCH',
        body: { deleted_at: new Date().toISOString() },
      });
      return true;
    },

    async ownShop(profile) {
      const account = await requireAccount();
      if (account.role !== 'owner') throw new Error('Sign in as a shop owner.');
      const uid = account.user.id;
      if (profile == null) {
        return JSON.stringify(await buildShopProfile(uid));
      }
      const fields = JSON.parse(profile);
      const existingRows = await sb().request(`/rest/v1/shops?owner_id=eq.${encodeURIComponent(uid)}&limit=1`);
      const existing = existingRows?.[0] || {};
      let avatarPath = existing.avatar_path || null;
      let bannerPath = existing.banner_path || null;

      for (const kind of ['avatar', 'banner']) {
        if (fields[kind] == null) continue;
        const file = this.photos.get(fields[kind]);
        if (!file) throw new Error('Please choose your photo again.');
        const storagePath = `${uid}/${kind}-${Date.now()}.jpg`;
        await sb().upload('shop-images', storagePath, file, file.type || 'image/jpeg');
        if (kind === 'avatar') avatarPath = storagePath;
        else bannerPath = storagePath;
      }

      const payload = {
        owner_id: uid,
        name: String(fields.name || '').trim(),
        area: String(fields.area || '').trim(),
        category: String(fields.category || 'Other').trim(),
        description: String(fields.description || '').trim(),
        avatar_path: avatarPath,
        banner_path: bannerPath,
        status: existing.status || 'Active',
      };
      if (fields.location === null) {
        payload.latitude = null;
        payload.longitude = null;
      } else if (fields.location && typeof fields.location === 'object') {
        payload.latitude = fields.location.latitude;
        payload.longitude = fields.location.longitude;
      }

      await sb().request('/rest/v1/shops?on_conflict=owner_id', {
        method: 'POST',
        headers: { Prefer: 'resolution=merge-duplicates' },
        body: payload,
      });
      return JSON.stringify(await buildShopProfile(uid));
    },

    async followShop(postId, following) {
      const account = await requireAccount();
      const postRows = await sb().request(`/rest/v1/posts?id=eq.${encodeURIComponent(postId)}&select=owner_id&limit=1`);
      const post = postRows?.[0];
      if (!post) throw new Error('Shop not found.');
      if (post.owner_id === account.user.id) throw new Error('You cannot follow your own shop.');
      if (following) {
        await sb().request('/rest/v1/shop_follows', {
          method: 'POST',
          headers: { Prefer: 'resolution=ignore-duplicates' },
          body: { follower_id: account.user.id, shop_owner_id: post.owner_id },
        });
      } else {
        await sb().request(
          `/rest/v1/shop_follows?follower_id=eq.${encodeURIComponent(account.user.id)}&shop_owner_id=eq.${encodeURIComponent(post.owner_id)}`,
          { method: 'DELETE' }
        );
      }
      const [followersRows, followingRows] = await Promise.all([
        sb().request(`/rest/v1/shop_follows?select=follower_id&shop_owner_id=eq.${encodeURIComponent(post.owner_id)}`),
        sb().request(`/rest/v1/shop_follows?select=shop_owner_id&follower_id=eq.${encodeURIComponent(post.owner_id)}`),
      ]);
      return JSON.stringify({
        followers: (followersRows || []).length,
        followingCount: (followingRows || []).length,
        following,
        ownShop: false,
      });
    },

    async shop(postId) {
      const postRows = await sb().request(`/rest/v1/posts?id=eq.${encodeURIComponent(postId)}&select=owner_id,shop_name,category&limit=1`);
      const post = postRows?.[0];
      if (!post) throw new Error('Could not load this shop.');
      return JSON.stringify(await buildShopProfile(post.owner_id, post));
    },

    async shopLookup(path) {
      const url = new URL(path, 'https://local.invalid/');
      if (url.pathname === '/search') {
        const mode = url.searchParams.get('mode') || 'shop';
        if (mode === 'nearby') {
          const lat = Number(url.searchParams.get('lat'));
          const lng = Number(url.searchParams.get('lng'));
          const rows = await sb().request('/rest/v1/rpc/nearby_shops', {
            method: 'POST',
            body: { lat, lng },
          });
          return JSON.stringify({
            shops: (rows || []).map((s) => ({
              id: s.id,
              name: s.name,
              area: s.area,
              category: s.category,
              distanceKm: s.distance_km,
              avatarUrl: s.avatar_path ? sb().publicUrl('shop-images', s.avatar_path) : null,
            })),
            posts: [],
          });
        }
        const q = (url.searchParams.get('q') || '').trim();
        const col = mode === 'area' ? 'area' : mode === 'category' ? 'category' : 'name';
        const shopRows = await sb().request(
          `/rest/v1/shops?select=id,name,area,category,avatar_path&status=eq.Active&deleted_at=is.null&${col}=ilike.*${encodeURIComponent(q)}*&order=name.asc&limit=50`
        );
        let posts = [];
        if (mode === 'all' && q) {
          const postRows = await sb().request(
            `/rest/v1/posts?select=*,post_media(*)&status=eq.Active&deleted_at=is.null&or=(title.ilike.*${encodeURIComponent(q)}*,details.ilike.*${encodeURIComponent(q)}*)&order=created_at.desc&limit=50`
          );
          posts = await formatPosts(postRows || []);
        }
        return JSON.stringify({
          shops: (shopRows || []).map((s) => ({
            id: s.id,
            name: s.name,
            area: s.area,
            category: s.category,
            avatarUrl: s.avatar_path ? sb().publicUrl('shop-images', s.avatar_path) : null,
          })),
          posts,
        });
      }

      const shopId = decodeURIComponent(url.pathname.slice(1));
      const rows = await sb().request(`/rest/v1/shops?id=eq.${encodeURIComponent(shopId)}&status=eq.Active&deleted_at=is.null&limit=1`);
      const s = rows?.[0];
      if (!s) throw new Error('Shop not found.');
      return JSON.stringify({ shop: await buildShopProfile(s.owner_id) });
    },

    async feed() {
      const rows = await sb().request(
        '/rest/v1/posts?select=*,post_media(*)&status=eq.Active&deleted_at=is.null&order=created_at.desc&limit=50'
      );
      return JSON.stringify(await formatPosts(rows || []));
    },

    choose(limit) {
      return new Promise((resolve, reject) => {
        const input = document.createElement('input');
        input.type = 'file';
        input.accept = 'image/*';
        input.multiple = true;
        input.hidden = true;
        document.body.appendChild(input);
        let reading = false;
        let done = false;
        const finish = (value, error) => {
          if (done) return;
          done = true;
          input.remove();
          window.removeEventListener('focus', focus);
          error ? reject(error) : resolve(JSON.stringify(value));
        };
        const focus = () => setTimeout(() => { if (!reading && !input.files?.length) finish([]); }, 500);
        window.addEventListener('focus', focus);
        input.addEventListener('cancel', () => finish([]), { once: true });
        input.addEventListener('change', async () => {
          reading = true;
          const urls = [];
          try {
            const files = Array.from(input.files || []);
            if (files.length > limit) throw new Error(`Choose up to ${limit} photos.`);
            for (const file of files) {
              if (!file.size || file.size > 15 * 1024 * 1024) throw new Error('Choose photos up to 15 MB each.');
              let bitmap;
              try { bitmap = await createImageBitmap(file); } catch { throw new Error('This photo format is not supported. Choose JPEG, PNG or WebP.'); }
              try {
                const scale = Math.min(1, 2048 / Math.max(bitmap.width, bitmap.height));
                const canvas = document.createElement('canvas');
                canvas.width = Math.max(1, Math.round(bitmap.width * scale));
                canvas.height = Math.max(1, Math.round(bitmap.height * scale));
                const context = canvas.getContext('2d');
                context.fillStyle = '#fff';
                context.fillRect(0, 0, canvas.width, canvas.height);
                context.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
                const blob = await new Promise((resolveBlob) => canvas.toBlob(resolveBlob, 'image/jpeg', 0.88));
                if (!blob || blob.size > 5 * 1024 * 1024) throw new Error('Choose a smaller photo.');
                const resized = new File([blob], 'photo.jpg', { type: 'image/jpeg' });
                const url = URL.createObjectURL(resized);
                this.photos.set(url, resized);
                urls.push(url);
              } finally {
                bitmap.close();
              }
            }
            finish(urls);
          } catch (error) {
            this.release(JSON.stringify(urls));
            finish([], error);
          }
        }, { once: true });
        try { input.click(); } catch { finish([], new Error('Could not open your photos.')); }
      });
    },

    release(json) {
      for (const url of JSON.parse(json)) {
        if (this.photos.has(url)) {
          URL.revokeObjectURL(url);
          this.photos.delete(url);
        }
      }
    },

    async publish(json) {
      const account = await requireAccount();
      if (account.role !== 'owner') throw new Error('Sign in as a shop owner to publish.');
      const uid = account.user.id;
      const input = JSON.parse(json);
      const { photos, musicUrl, musicName, ...details } = input;

      // Check idempotent retry
      const existing = await sb().request(
        `/rest/v1/posts?owner_id=eq.${encodeURIComponent(uid)}&request_id=eq.${encodeURIComponent(details.requestId)}&select=*,post_media(*)&limit=1`
      );
      if (existing?.[0]) {
        const [formatted] = await formatPosts([existing[0]]);
        return JSON.stringify(formatted);
      }

      const inserted = await sb().request('/rest/v1/posts', {
        method: 'POST',
        headers: { Prefer: 'return=representation' },
        body: {
          owner_id: uid,
          request_id: details.requestId,
          shop_name: details.shop,
          title: details.title,
          category: details.category,
          price: details.price || '',
          details: details.details || '',
          show_price: !!details.showPrice,
          show_period: details.showPeriod !== false,
          start_date: details.startDate,
          end_date: details.endDate,
          status: 'Active',
        },
      });
      const post = inserted?.[0];
      if (!post) throw new Error('Could not publish this post. Please try again.');

      await sb().request('/rest/v1/shops?on_conflict=owner_id', {
        method: 'POST',
        headers: { Prefer: 'resolution=ignore-duplicates' },
        body: { owner_id: uid, name: details.shop, category: details.category, status: 'Active' },
      });

      const mediaRows = [];
      let pos = 0;
      for (const photo of photos) {
        let file = this.photos.get(photo);
        if (!file) {
          if (!/^assets\/images\/add_photo_[123]\.png$/.test(photo)) {
            throw new Error('Please select your photos again.');
          }
          const response = await fetch(new URL(`assets/${photo}`, document.baseURI));
          if (!response.ok) throw new Error('Could not load the selected photo.');
          file = new File([await response.blob()], 'photo.png', { type: 'image/png' });
        }
        const ext = file.type === 'image/png' ? 'png' : file.type === 'image/webp' ? 'webp' : 'jpg';
        const storagePath = `${uid}/${post.id}/${pos}.${ext}`;
        await sb().upload('post-media', storagePath, file, file.type || 'image/jpeg');
        mediaRows.push({
          post_id: post.id,
          kind: 'photo',
          position: pos,
          mime: file.type || 'image/jpeg',
          name: file.name || 'photo.jpg',
          storage_path: storagePath,
        });
        pos++;
      }

      if (musicUrl) {
        if (!musicUrl.startsWith(`blob:${location.origin}/`)) {
          throw new Error('Please select your music again.');
        }
        const music = await (await fetch(musicUrl)).blob();
        const storagePath = `${uid}/${post.id}/music-${Date.now()}`;
        await sb().upload('post-media', storagePath, music, music.type || 'audio/mpeg');
        mediaRows.push({
          post_id: post.id,
          kind: 'music',
          position: pos,
          mime: music.type || 'audio/mpeg',
          name: musicName || 'music',
          storage_path: storagePath,
        });
      }

      if (mediaRows.length) {
        await sb().request('/rest/v1/post_media', {
          method: 'POST',
          body: mediaRows,
        });
      }

      try {
        await sb().request('/rest/v1/notifications', {
          method: 'POST',
          body: { title: details.shop, body: details.title, audience: 'customer', post_id: post.id },
        });
      } catch {}

      const reloaded = await sb().request(`/rest/v1/posts?id=eq.${encodeURIComponent(post.id)}&select=*,post_media(*)&limit=1`);
      const [formatted] = await formatPosts(reloaded || [post]);
      return JSON.stringify(formatted);
    },
  };
})();
