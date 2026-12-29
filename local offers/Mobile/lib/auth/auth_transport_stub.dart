Future<String> readSession() async => 'null';
Future<String> googleLogin(String role) async =>
    throw Exception('Google login is available in the web app.');
Future<void> serverLogout() async {}
Future<String> phoneLogin(String role, String phone, String password) async =>
    throw Exception('Mobile number login is available in the web app.');
