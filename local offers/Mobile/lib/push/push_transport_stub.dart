import 'dart:convert';
import '../supabase/supabase_io.dart';

Future<String> enablePush() async =>
    'In-app notifications enabled for this account.';
Future<String> disablePush() async => 'Notifications disabled on this device.';

Future<String> readInbox() async {
  if (isFlutterTest || SupabaseIoSession.user == null) return '[]';
  final uid = SupabaseIoSession.user!['id'] as String;
  final role = SupabaseIoSession.role ?? 'customer';
  final res = await supabaseHttp(
      '$supabaseUrl/rest/v1/notifications?audience=in.(all,$role)&order=created_at.desc&limit=50');
  final items = (res['data'] as List? ?? []).cast<Map<String, dynamic>>();
  final readsRes = await supabaseHttp(
      '$supabaseUrl/rest/v1/notification_reads?select=notification_id&user_id=eq.$uid&role=eq.$role');
  final readIds = (readsRes['data'] as List? ?? [])
      .map((r) => r['notification_id'] as String)
      .toSet();
  return jsonEncode(items
      .map((n) => {
            'id': n['id'],
            'postId': n['post_id'],
            'title': n['title'],
            'body': n['body'],
            'createdAt': DateTime.tryParse(n['created_at'] as String? ?? '')
                    ?.millisecondsSinceEpoch ??
                0,
            'isRead': readIds.contains(n['id']) ? 1 : 0,
          })
      .toList());
}

Future<void> markInboxRead(String ids) async {
  if (isFlutterTest || SupabaseIoSession.user == null) return;
  final uid = SupabaseIoSession.user!['id'] as String;
  final role = SupabaseIoSession.role ?? 'customer';
  final list = (jsonDecode(ids) as List).cast<String>();
  if (list.isEmpty) return;
  await supabaseHttp(
    '$supabaseUrl/rest/v1/notification_reads',
    method: 'POST',
    headers: {'Prefer': 'resolution=ignore-duplicates'},
    body: list
        .map((id) => {'user_id': uid, 'role': role, 'notification_id': id})
        .toList(),
  );
}

Future<String> readNotificationOffer(String id) async =>
    throw UnsupportedError('Offer unavailable');
