import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_offer_shop/screens/phone_number_login_screen.dart';

void main() {
  testWidgets(
      'legacy password setup keeps the existing number and completes without popping the root page',
      (tester) async {
    var completed = false;
    await tester.pumpWidget(MaterialApp(
        home: PhoneNumberLoginScreen(
            role: 'customer',
            initialPhone: '0123456789',
            passwordSetup: true,
            signIn: (role, phone, password) async {
              expect(phone, '0123456789');
              expect(password, 'Test passphrase 42');
            },
            onSuccess: () => completed = true)));
    expect(
        tester.widget<TextFormField>(find.byType(TextFormField).at(0)).enabled,
        isFalse);
    await tester.enterText(
        find.byType(TextFormField).at(1), 'Test passphrase 42');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(find.byType(PhoneNumberLoginScreen), findsOneWidget);
  });
  for (final role in ['customer', 'owner']) {
    testWidgets(
        '$role phone entry validates ten digits and returns success without OTP',
        (tester) async {
      final calls = <String>[];
      bool? result;
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (context) => Scaffold(
                    body: TextButton(
                        onPressed: () async {
                          result = await Navigator.of(context)
                              .push<bool>(MaterialPageRoute(
                                  builder: (_) => PhoneNumberLoginScreen(
                                      role: role,
                                      signIn: (r, p, password) async {
                                        calls.add('$r:$p:$password');
                                      })));
                        },
                        child: const Text('Open')),
                  ))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Enter exactly 10 digits.'), findsOneWidget);
      expect(calls, isEmpty);
      await tester.enterText(find.byType(TextFormField).at(0), '0123456789');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      expect(find.text('Use 8 to 128 characters.'), findsOneWidget);
      await tester.enterText(
          find.byType(TextFormField).at(1), 'Test passphrase 42');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(calls, ['$role:0123456789:Test passphrase 42']);
      expect(result, isTrue);
    });
  }
  testWidgets(
      'failed phone save keeps the form open and shows the server error',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: PhoneNumberLoginScreen(
            role: 'customer',
            signIn: (role, phone, password) async =>
                throw Exception('Connection failed'))));
    await tester.enterText(find.byType(TextFormField).at(0), '9999999999');
    await tester.enterText(
        find.byType(TextFormField).at(1), 'Test passphrase 42');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Connection failed'), findsOneWidget);
    expect(find.byType(PhoneNumberLoginScreen), findsOneWidget);
  });
}
