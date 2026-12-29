import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_offer_shop/screens/customer_home_screen.dart';
import 'package:local_offer_shop/screens/shop_owner_home_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final fonts = FontLoader('Poppins')
      ..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Poppins-Bold.ttf'));
    await fonts.load();
  });
  for (final role in ['customer', 'owner']) {
    testWidgets('$role home displays an empty feed when no shop has posted',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(fontFamily: 'Poppins'),
        home: role == 'customer'
            ? const CustomerHomeScreen()
            : const ShopOwnerHomeScreen(),
      ));
      await tester.pump();

      expect(find.text('No shop posts yet.'), findsOneWidget);
      expect(find.byKey(ValueKey('open-$role-original')), findsNothing);
      expect(find.byKey(ValueKey('open-$role-burger')), findsNothing);
    });
  }
}
