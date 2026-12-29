import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_offer_shop/account_settings.dart';
import 'package:local_offer_shop/screens/customer_profile_screen.dart';
import 'package:local_offer_shop/screens/owner_profile_screen.dart';
import 'package:local_offer_shop/screens/settings_screen.dart';
import 'package:local_offer_shop/subscription.dart';
import 'package:local_offer_shop/widgets/account_nav_bar.dart';

void main() {
  setUp(() {
    customerSettings.delete();
    ownerSettings.delete();
  });

  Future<void> start(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: page));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  for (final account in AccountKind.values) {
    testWidgets('${account.name} profile gear opens all settings',
        (tester) async {
      await start(
          tester,
          account == AccountKind.customer
              ? const CustomerProfileScreen()
              : const OwnerProfileScreen());
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      for (final label in [
        'Account Details',
        'Location Settings',
        'Notifications',
        'Privacy & Security',
        'Help & Support',
        'About & Legal',
        'Delete Account',
        'Logout'
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('${account.name} validates and persists details and location',
        (tester) async {
      final settings = settingsFor(account);
      await start(tester, SettingsScreen(account: account));
      await tap(tester, 'Account Details');
      await tester.enterText(find.byType(TextFormField).at(0), '');
      await tester.enterText(find.byType(TextFormField).at(1), '123');
      await tester.enterText(find.byType(TextFormField).at(2), 'invalid');
      await tap(tester, 'Save Changes');
      expect(find.text('Enter Name'), findsOneWidget);
      expect(find.text('Enter a valid Indian mobile number'), findsOneWidget);
      expect(find.text('Enter a valid email address'), findsOneWidget);
      await tester.enterText(
          find.byType(TextFormField).at(0), 'Test ${account.name}');
      await tester.enterText(find.byType(TextFormField).at(1), '9876543210');
      await tester.enterText(
          find.byType(TextFormField).at(2), 'test@example.com');
      await tap(tester, 'Save Changes');
      expect(settings.name, 'Test ${account.name}');
      expect(AccountSettings(account).email, 'test@example.com');
      final other =
          account == AccountKind.customer ? ownerSettings : customerSettings;
      expect(other.name, isNot('Test ${account.name}'));
      await tap(tester, 'Location Settings');
      await tester.enterText(find.byType(TextFormField).at(0), 'Madurai');
      await tester.enterText(find.byType(TextFormField).at(1), 'Anna Nagar');
      await tap(tester, 'Save Changes');
      expect(AccountSettings(account).city, 'Madurai');
      expect(AccountSettings(account).area, 'Anna Nagar');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('preferences persist and support and legal controls open',
      (tester) async {
    await start(tester, const SettingsScreen(account: AccountKind.customer));
    await tap(tester, 'Notifications');
    expect(find.text('Enable on this device'), findsOneWidget);
    expect(find.text('Disable on this device'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, 'Privacy & Security');
    await tap(tester, 'Show mobile number');
    expect(AccountSettings(AccountKind.customer).enabled('showPhone'), isTrue);
    await tap(tester, 'Account security');
    expect(find.textContaining('Google Sign-In is verified by the server.'), findsOneWidget);
    await tap(tester, 'Close');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, 'Help & Support');
    await tap(tester, 'How do I install the app?');
    expect(find.textContaining('Use Install app'), findsOneWidget);
    await tester.enterText(
        find.byType(TextFormField), 'The offer page needs help loading.');
    await tap(tester, 'Save report draft');
    expect(AccountSettings(AccountKind.customer).report,
        'The offer page needs help loading.');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, 'About & Legal');
    for (final title in ['About app', 'Terms of Service', 'Privacy Policy']) {
      await tap(tester, title);
    }
    expect(find.textContaining('Published Privacy Policy'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('delete requires confirmation and removes only selected account',
      (tester) async {
    customerSettings.save({'name': 'Customer edit'});
    ownerSettings.save({'name': 'Owner edit'});
    CustomerSubscription.active.value = true;
    await start(tester, const SettingsScreen(account: AccountKind.customer));
    await tap(tester, 'Delete Account');
    await tap(tester, 'Cancel');
    expect(customerSettings.name, 'Customer edit');
    await tap(tester, 'Delete Account');
    await tap(tester, 'Delete local account');
    expect(AccountSettings(AccountKind.customer).name, 'Veera Kumar');
    expect(ownerSettings.name, 'Owner edit');
    expect(CustomerSubscription.active.value, isFalse);
    expect(find.text("I'm a Customer"), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
  });

  testWidgets(
      'logout retains details, clears role session and returns to welcome',
      (tester) async {
    ownerSettings.save({'name': 'My shop'});
    ShopSubscription.active.value = true;
    await start(tester, const SettingsScreen(account: AccountKind.owner));
    await tap(tester, 'Logout');
    await tap(tester, 'Cancel');
    expect(ShopSubscription.active.value, isTrue);
    await tap(tester, 'Logout');
    await tap(tester, 'Logout');
    expect(ShopSubscription.active.value, isFalse);
    expect(AccountSettings(AccountKind.owner).name, 'My shop');
    expect(find.text("I'm a Customer"), findsOneWidget);
  });
}
