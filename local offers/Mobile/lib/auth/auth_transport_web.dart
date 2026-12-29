import 'dart:js_interop';

@JS('localOffersAuth.session')
external JSPromise<JSString> _session();
@JS('localOffersAuth.login')
external JSPromise<JSString> _login(String role);
@JS('localOffersAuth.phoneLogin')
external JSPromise<JSString> _phoneLogin(
    String role, String phone, String password);
@JS('localOffersAuth.logout')
external JSPromise<JSAny?> _logout();

Future<String> readSession() async => (await _session().toDart).toDart;
Future<String> googleLogin(String role) async =>
    (await _login(role).toDart).toDart;
Future<String> phoneLogin(String role, String phone, String password) async =>
    (await _phoneLogin(role, phone, password).toDart).toDart;
Future<void> serverLogout() async {
  await _logout().toDart;
}
