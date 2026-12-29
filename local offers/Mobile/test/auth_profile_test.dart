import 'package:flutter_test/flutter_test.dart';
import 'package:local_offer_shop/account_settings.dart';
import 'package:local_offer_shop/widgets/account_nav_bar.dart';

void main() {
  test(
      'phone identity shows its entered number without leaking it to another account',
      () {
    final settings = AccountSettings(AccountKind.owner);
    settings.bindIdentity('phone-profile-test',
        name: 'Local Offers User', email: '', phone: '0123456789');
    expect(settings.phone, '0123456789');
    expect(settings.email, '');
    settings.bindIdentity('google-profile-test',
        name: 'Google User', email: 'example@example.com');
    expect(settings.phone, '');
    settings.dispose();
  });
  test(
      'Google users have separate local profile preferences and keep Google identity defaults',
      () {
    final settings = AccountSettings(AccountKind.customer);
    settings.bindIdentity('test-google-a',
        name: 'Account A', email: 'a@example.com');
    expect(settings.name, 'Account A');
    expect(settings.email, 'a@example.com');
    expect(settings.phone, '');
    settings.save({'phone': '9876543210', 'city': 'Madurai'});
    settings.bindIdentity('test-google-b',
        name: 'Account B', email: 'b@example.com');
    expect(settings.name, 'Account B');
    expect(settings.phone, '');
    expect(settings.city, 'Tirunelveli');
    settings.bindIdentity('test-google-a',
        name: 'Account A', email: 'a@example.com');
    expect(settings.phone, '9876543210');
    expect(settings.city, 'Madurai');
    settings.delete();
    settings.dispose();
  });
}
