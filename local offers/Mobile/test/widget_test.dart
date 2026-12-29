import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_offer_shop/main.dart';

void main() {
  testWidgets('welcome opens customer and shop owner login', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const LocalOfferApp());
    await tester.pump();

    expect(find.textContaining('Welcome'), findsOneWidget);
    expect(find.text("I'm a Customer"), findsOneWidget);
    expect(find.text("I'm a Shop Owner"), findsOneWidget);

    await tester.tap(find.text("I'm a Customer"));
    await tester.pumpAndSettle();
    expect(find.text('Customer Login'), findsOneWidget);
    expect(find.text('Get exclusive local offers'), findsOneWidget);

    await tester.ensureVisible(find.text('Change account type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change account type'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text("I'm a Shop Owner"));
    await tester.tap(find.text("I'm a Shop Owner"));
    await tester.pumpAndSettle();
    expect(find.text('Shop Owner Login'), findsOneWidget);
    expect(find.text('Create and manage offers'), findsOneWidget);
  });
}
