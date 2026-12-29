import 'dart:convert';
import '../account_settings.dart';
import '../widgets/account_nav_bar.dart';
import 'auth_transport.dart';
import '../subscription.dart';

Map<String, dynamic>? currentAuthSession;

Map<String, dynamic>? _accept(String text) {
  final value = jsonDecode(text);
  if (value == null) {
    currentAuthSession = null;
    clearSubscriptions();
    return null;
  }
  final session = Map<String, dynamic>.from(value as Map);
  final user = Map<String, dynamic>.from(session['user'] as Map);
  if (!['customer', 'owner'].contains(session['role']) ||
      user['id'] is! String) {
    throw const FormatException('Invalid session');
  }
  currentAuthSession = session;
  clearSubscriptions();
  for (final account in AccountKind.values) {
    settingsFor(account).bindIdentity(user['id'] as String,
        name: user['name'] as String?,
        email: user['email'] as String?,
        phone: user['phone'] as String?);
  }
  return session;
}

Future<Map<String, dynamic>?> restoreAuthSession() async {
  try {
    final session = _accept(await readSession());
    if (session != null) {
      try {
        await refreshSubscription();
      } catch (_) {}
    }
    return session;
  } catch (_) {
    return null;
  }
}

Future<void> signInGoogle(String role) async {
  final session = _accept(await googleLogin(role));
  if (session == null || session['role'] != role) {
    throw Exception('Google sign-in failed. Please try again.');
  }
  try {
    await refreshSubscription();
  } catch (_) {}
}

Future<void> signInPhone(String role, String phone, String password) async {
  final session = _accept(await phoneLogin(role, phone, password));
  if (session == null || session['role'] != role) {
    throw Exception('Could not continue. Please try again.');
  }
  try {
    await refreshSubscription();
  } catch (_) {}
}

Future<void> signOutGoogle() async {
  if (currentAuthSession != null) await serverLogout();
  currentAuthSession = null;
  clearSubscriptions();
}

void clearAuthProfile() {
  for (final account in AccountKind.values) {
    settingsFor(account).bindIdentity(null);
  }
}
