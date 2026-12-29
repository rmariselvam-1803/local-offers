import 'dart:convert';
import '../supabase/supabase_io.dart';

Future<String> readBilling() async {
  if (isFlutterTest ||
      SupabaseIoSession.user == null ||
      SupabaseIoSession.role == null) {
    throw UnsupportedError('Sign in to view subscription status.');
  }
  final uid = SupabaseIoSession.user!['id'] as String;
  final role = SupabaseIoSession.role!;
  final res = await supabaseHttp(
      '$supabaseUrl/rest/v1/subscriptions?user_id=eq.$uid&role=eq.$role');
  final list = (res['data'] as List? ?? []).cast<Map<String, dynamic>>();
  final row = list.isEmpty ? null : list.first;
  final expiresAt = row?['expires_at'] == null
      ? null
      : DateTime.tryParse(row!['expires_at'] as String)?.millisecondsSinceEpoch;
  final startsAt = row?['starts_at'] == null
      ? null
      : DateTime.tryParse(row!['starts_at'] as String)?.millisecondsSinceEpoch;
  final active = row?['status'] == 'active' &&
      expiresAt != null &&
      expiresAt > DateTime.now().millisecondsSinceEpoch;
  return jsonEncode({
    'role': role,
    'mode': 'free',
    'plan': role == 'owner' ? 'Business Plan' : 'Standard Plan',
    'active': active,
    'trial': row?['is_trial'] == true,
    'startsAt': startsAt,
    'expiresAt': expiresAt,
    'trialAvailable': role == 'customer' && row == null,
    'amount': 0,
    'renewalAmount': 0,
    'currency': 'INR',
    'automaticRenewal': false,
    'configured': true,
    'history': row == null
        ? []
        : [
            {
              'id': '$uid:$role',
              'amount': 0,
              'status': active ? 'paid' : 'expired',
              'createdAt': startsAt,
              'expiresAt': expiresAt,
            }
          ],
  });
}

Future<String> checkoutBilling() async {
  if (isFlutterTest ||
      SupabaseIoSession.user == null ||
      SupabaseIoSession.role == null) {
    throw UnsupportedError('Sign in to activate subscription.');
  }
  final uid = SupabaseIoSession.user!['id'] as String;
  final role = SupabaseIoSession.role!;
  final now = DateTime.now().toUtc();
  final expiry = role == 'customer'
      ? now.add(const Duration(days: 60))
      : now.add(const Duration(days: 365));
  await supabaseHttp(
    '$supabaseUrl/rest/v1/subscriptions',
    method: 'POST',
    headers: {'Prefer': 'resolution=merge-duplicates'},
    body: {
      'user_id': uid,
      'role': role,
      'plan': role == 'owner' ? 'Business Plan (Free)' : 'Standard Plan (Free)',
      'status': 'active',
      'is_trial': role == 'customer',
      'starts_at': now.toIso8601String(),
      'expires_at': expiry.toIso8601String(),
    },
  );
  return readBilling();
}
