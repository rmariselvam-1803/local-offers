import 'dart:convert';
import '../supabase/supabase_io.dart';

Map<String, dynamic> _presentPost(
  Map<String, dynamic> row,
  Map<String, String?> shopAvatars,
  Set<String> followingOwners,
  Set<String> likedIds,
  Set<String> savedIds,
) {
  final media = (row['post_media'] as List? ?? [])
      .cast<Map<String, dynamic>>()
    ..sort((a, b) => ((a['position'] as num?) ?? 0)
        .compareTo((b['position'] as num?) ?? 0));
  final photos = media
      .where((m) => m['kind'] == 'photo')
      .map((m) => supabasePublicUrl('post-media', m['storage_path'] as String?))
      .where((u) => u.isNotEmpty)
      .toList();
  final music = media.cast<Map<String, dynamic>?>().firstWhere(
        (m) => m?['kind'] == 'music',
        orElse: () => null,
      );
  final ownerId = row['owner_id'] as String;
  final postId = row['id'] as String;
  final avatarPath = shopAvatars[ownerId];
  final createdAtStr = row['created_at'] as String?;
  final createdAt = createdAtStr == null
      ? 0
      : DateTime.tryParse(createdAtStr)?.millisecondsSinceEpoch ?? 0;
  return {
    'id': postId,
    'shopKey': ownerId,
    'shopAvatarUrl':
        avatarPath == null ? null : supabasePublicUrl('shop-images', avatarPath),
    'liked': likedIds.contains(postId),
    'saved': savedIds.contains(postId),
    'canDelete': SupabaseIoSession.user?['id'] == ownerId,
    'following': followingOwners.contains(ownerId),
    'shop': row['shop_name'],
    'title': row['title'],
    'category': row['category'],
    'price': row['price'] ?? '',
    'details': row['details'] ?? '',
    'showPrice': row['show_price'] == true,
    'showPeriod': row['show_period'] == true,
    'startDate': row['start_date'],
    'endDate': row['end_date'],
    'createdAt': createdAt,
    'images': photos,
    'music': music == null
        ? null
        : {
            'url': supabasePublicUrl(
                'post-media', music['storage_path'] as String?),
            'name': music['name'],
            'clipSeconds': 30,
          },
  };
}

Future<String> readPosts() async {
  if (isFlutterTest) return '[]';
  final res = await supabaseHttp(
    '$supabaseUrl/rest/v1/posts?select=*,post_media(*)&status=eq.Active&deleted_at=is.null&order=created_at.desc&limit=50',
  );
  if (res['status'] != 200 || res['data'] is! List) {
    throw Exception('Could not load posts.');
  }
  final rows = (res['data'] as List).cast<Map<String, dynamic>>();
  final shopsRes = await supabaseHttp(
      '$supabaseUrl/rest/v1/shops?select=owner_id,avatar_path&status=eq.Active&deleted_at=is.null');
  final avatars = <String, String?>{};
  if (shopsRes['data'] is List) {
    for (final s in (shopsRes['data'] as List).cast<Map<String, dynamic>>()) {
      avatars[s['owner_id'] as String] = s['avatar_path'] as String?;
    }
  }
  final uid = SupabaseIoSession.user?['id'] as String?;
  final following = <String>{};
  final liked = <String>{};
  final saved = <String>{};
  if (uid != null) {
    final fRes = await supabaseHttp(
        '$supabaseUrl/rest/v1/shop_follows?select=shop_owner_id&follower_id=eq.$uid');
    if (fRes['data'] is List) {
      for (final r in (fRes['data'] as List).cast<Map<String, dynamic>>()) {
        following.add(r['shop_owner_id'] as String);
      }
    }
    final aRes = await supabaseHttp(
        '$supabaseUrl/rest/v1/customer_post_activity?select=post_id,kind&user_id=eq.$uid');
    if (aRes['data'] is List) {
      for (final r in (aRes['data'] as List).cast<Map<String, dynamic>>()) {
        if (r['kind'] == 'liked') liked.add(r['post_id'] as String);
        if (r['kind'] == 'saved') saved.add(r['post_id'] as String);
      }
    }
  }
  return jsonEncode(rows
      .map((r) => _presentPost(r, avatars, following, liked, saved))
      .toList());
}

Future<void> removePost(String id) async {
  if (isFlutterTest) return;
  final res = await supabaseHttp(
    '$supabaseUrl/rest/v1/posts?id=eq.${Uri.encodeComponent(id)}',
    method: 'PATCH',
    headers: {'Prefer': 'return=minimal'},
    body: {'deleted_at': DateTime.now().toUtc().toIso8601String()},
  );
  if ((res['status'] as int) >= 300) {
    throw Exception('Could not delete this post.');
  }
}

Future<String> readOwnShop([String? profile]) async =>
    throw UnsupportedError('Use the web app to edit shop photos.');

Future<String> sendShopFollow(String id, bool following) async {
  if (isFlutterTest || SupabaseIoSession.user == null) {
    throw UnsupportedError('Sign in to follow shops.');
  }
  final postRes = await supabaseHttp(
      '$supabaseUrl/rest/v1/posts?select=owner_id&id=eq.${Uri.encodeComponent(id)}');
  final rows = postRes['data'] as List? ?? [];
  if (rows.isEmpty) throw Exception('Shop not found.');
  final ownerId = rows.first['owner_id'] as String;
  final uid = SupabaseIoSession.user!['id'] as String;
  if (following) {
    await supabaseHttp(
      '$supabaseUrl/rest/v1/shop_follows',
      method: 'POST',
      headers: {'Prefer': 'resolution=ignore-duplicates'},
      body: {'follower_id': uid, 'shop_owner_id': ownerId},
    );
  } else {
    await supabaseHttp(
      '$supabaseUrl/rest/v1/shop_follows?follower_id=eq.$uid&shop_owner_id=eq.$ownerId',
      method: 'DELETE',
    );
  }
  final cntRes = await supabaseHttp(
      '$supabaseUrl/rest/v1/shop_follows?select=follower_id&shop_owner_id=eq.$ownerId');
  final followers = (cntRes['data'] as List? ?? []).length;
  return jsonEncode({
    'followers': followers,
    'followingCount': 0,
    'following': following,
    'ownShop': uid == ownerId,
  });
}

Future<String> readPostShop(String postId) async =>
    throw UnsupportedError('Shop profile details require the web app.');

Future<String> sendPost(String json) async =>
    throw Exception('Publish posts with media from the web app.');

Future<String> pickPhotos(int limit) async => '[]';
void releasePhotos(String json) {}

Future<String> readShopLookup(String path) async {
  if (isFlutterTest) return '{"shops":[],"posts":[]}';
  final uri = Uri.parse(path);
  if (uri.path == 'search' && uri.queryParameters['mode'] == 'nearby') {
    final lat = double.tryParse(uri.queryParameters['lat'] ?? '') ?? 0;
    final lng = double.tryParse(uri.queryParameters['lng'] ?? '') ?? 0;
    final res = await supabaseHttp(
      '$supabaseUrl/rest/v1/rpc/nearby_shops',
      method: 'POST',
      body: {'lat': lat, 'lng': lng},
    );
    final list = (res['data'] as List? ?? []).cast<Map<String, dynamic>>();
    return jsonEncode({
      'shops': list
          .map((s) => {
                'id': s['id'],
                'name': s['name'],
                'area': s['area'],
                'category': s['category'],
                'distanceKm': s['distance_km'],
                'avatarUrl': s['avatar_path'] == null
                    ? null
                    : supabasePublicUrl(
                        'shop-images', s['avatar_path'] as String?),
              })
          .toList(),
      'posts': [],
    });
  }
  final q = (uri.queryParameters['q'] ?? '').trim();
  final res = await supabaseHttp(
    '$supabaseUrl/rest/v1/shops?select=id,name,area,category,avatar_path&status=eq.Active&deleted_at=is.null&name=ilike.*${Uri.encodeComponent(q)}*&limit=50',
  );
  final shops = (res['data'] as List? ?? []).cast<Map<String, dynamic>>();
  return jsonEncode({
    'shops': shops
        .map((s) => {
              'id': s['id'],
              'name': s['name'],
              'area': s['area'],
              'category': s['category'],
              'avatarUrl': s['avatar_path'] == null
                  ? null
                  : supabasePublicUrl('shop-images', s['avatar_path'] as String?),
            })
        .toList(),
    'posts': [],
  });
}

Future<String> readCurrentLocation() async =>
    throw UnsupportedError('GPS lookup requires browser location.');

Future<String> requestCustomerProfile(String path, String method,
    [String? photo]) async {
  if (isFlutterTest || SupabaseIoSession.user == null) {
    return '{"liked":[],"saved":[],"viewed":[],"shops":[],"photoUrl":null}';
  }
  final uid = SupabaseIoSession.user!['id'] as String;
  final parts = path.split('/');
  if (parts.length == 3 && parts[0] == 'posts') {
    final postId = parts[1];
    final kind = parts[2];
    if (method == 'PUT') {
      await supabaseHttp(
        '$supabaseUrl/rest/v1/customer_post_activity',
        method: 'POST',
        headers: {'Prefer': 'resolution=merge-duplicates'},
        body: {'user_id': uid, 'post_id': postId, 'kind': kind},
      );
    } else {
      await supabaseHttp(
        '$supabaseUrl/rest/v1/customer_post_activity?user_id=eq.$uid&post_id=eq.$postId&kind=eq.$kind',
        method: 'DELETE',
      );
    }
    return '{"ok":true}';
  }
  return '{"liked":[],"saved":[],"viewed":[],"shops":[],"photoUrl":null}';
}
