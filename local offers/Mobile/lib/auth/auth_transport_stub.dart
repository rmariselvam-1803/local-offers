import 'dart:convert';
import '../supabase/supabase_io.dart';

Future<String> readSession() async {
  if (isFlutterTest ||
      SupabaseIoSession.accessToken == null ||
      SupabaseIoSession.user == null ||
      SupabaseIoSession.role == null) {
    return 'null';
  }
  return jsonEncode({
    'user': SupabaseIoSession.user,
    'role': SupabaseIoSession.role,
  });
}

Future<String> googleLogin(String role) async =>
    throw Exception(
        'Google login is available in the web app. Use Mobile Number login here.');

Future<void> serverLogout() async {
  if (!isFlutterTest && SupabaseIoSession.accessToken != null) {
    try {
      await supabaseHttp('$supabaseUrl/auth/v1/logout', method: 'POST');
    } catch (_) {}
  }
  SupabaseIoSession.clear();
}

Future<String> phoneLogin(String role, String phone, String password) async {
  if (isFlutterTest) {
    throw Exception('Mobile number login is unavailable in test mode.');
  }
  final res = await supabaseHttp(
    '$supabaseUrl/functions/v1/phone-auth',
    method: 'POST',
    body: {'role': role, 'phone': phone, 'password': password},
  );
  final status = res['status'] as int;
  final data = res['data'] as Map<String, dynamic>?;
  if (status < 200 || status >= 300 || data == null) {
    throw Exception(data?['error'] ?? 'Could not sign in. Please try again.');
  }
  final session = data['session'] as Map<String, dynamic>?;
  SupabaseIoSession.accessToken = session?['access_token'] as String?;
  SupabaseIoSession.refreshToken = session?['refresh_token'] as String?;
  SupabaseIoSession.user = data['user'] as Map<String, dynamic>?;
  SupabaseIoSession.role = data['role'] as String?;
  return jsonEncode({'user': data['user'], 'role': data['role']});
}
