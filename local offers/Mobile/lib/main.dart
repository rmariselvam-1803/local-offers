import 'package:flutter/material.dart';

import 'screens/welcome_screen.dart';
import 'screens/customer_home_screen.dart';
import 'screens/shop_owner_home_screen.dart';
import 'auth/auth_session.dart';
import 'screens/phone_number_login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LocalOfferApp());
}

class LocalOfferApp extends StatelessWidget {
  const LocalOfferApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Local Offer Shop',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'Poppins',
        fontFamilyFallback: const ['Segoe UI', 'Roboto'],
        splashFactory: InkRipple.splashFactory,
      ),
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();
  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late Future<Map<String, dynamic>?> _session = restoreAuthSession();
  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
      future: _session,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final session = snapshot.data;
        if (session == null) return const WelcomeScreen();
        final user = session['user'] as Map;
        if (user['provider'] == 'phone' && user['passwordSet'] != true) {
          return PhoneNumberLoginScreen(
            role: session['role'] as String,
            initialPhone: user['phone'] as String,
            passwordSetup: true,
            onSuccess: () => setState(() {
              _session = Future.value(currentAuthSession);
            }),
            onCancel: () => setState(() {
              _session = Future.value(null);
            }),
          );
        }
        return session['role'] == 'owner'
            ? const ShopOwnerHomeScreen()
            : const CustomerHomeScreen();
      });
}

class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
