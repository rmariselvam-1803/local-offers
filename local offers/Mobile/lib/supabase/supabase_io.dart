import 'dart:convert';
import 'dart:io';

const String supabaseUrl = 'https://ooythqzreyosvfzwanfp.supabase.co';
const String supabaseAnonKey = 'sb_publishable_8njBzWSe_Pw4mTlZ_MO2tw_jI0MOZ_E';

bool get isFlutterTest => Platform.environment.containsKey('FLUTTER_TEST');

class SupabaseIoSession {
  static String? accessToken;
  static String? refreshToken;
  static String? role;
  static Map<String, dynamic>? user;

  static void clear() {
    accessToken = null;
    refreshToken = null;
    role = null;
    user = null;
  }
}

Future<Map<String, dynamic>> supabaseHttp(
  String url, {
  String method = 'GET',
  Map<String, String>? headers,
  Object? body,
}) async {
  final client = HttpClient();
  try {
    final req = await client.openUrl(method, Uri.parse(url));
    req.headers.set('apikey', supabaseAnonKey);
    if (SupabaseIoSession.accessToken != null) {
      req.headers.set('Authorization', 'Bearer ${SupabaseIoSession.accessToken}');
    }
    headers?.forEach(req.headers.set);
    if (body != null) {
      if (body is String) {
        req.headers.contentType = ContentType.json;
        req.write(body);
      } else if (body is List<int>) {
        req.add(body);
      } else {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(body));
      }
    }
    final res = await req.close();
    final text = await utf8.decoder.bind(res).join();
    final dynamic parsed = text.isEmpty ? null : jsonDecode(text);
    return {'status': res.statusCode, 'data': parsed};
  } finally {
    client.close();
  }
}

String supabasePublicUrl(String bucket, String? path) =>
    path == null || path.isEmpty
        ? ''
        : '$supabaseUrl/storage/v1/object/public/$bucket/$path';
