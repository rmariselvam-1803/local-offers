import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_offer_shop/screens/add_post_screen.dart';
import 'package:local_offer_shop/widgets/account_nav_bar.dart';
import 'package:local_offer_shop/widgets/home_post_feed.dart';

Map<String, dynamic> post() => {
      'id': 'server-post-1',
      'shop': 'Live Shop',
      'title': 'Live shop offer',
      'category': 'Fashion',
      'price': '499',
      'details': 'Available now',
      'showPrice': true,
      'showPeriod': true,
      'startDate': '2026-10-29',
      'endDate': '2026-11-05',
      'createdAt': 1,
      'images': ['assets/images/add_photo_1.png'],
      'music': null
    };
void main() {
  setUpAll(() async {
    final fonts = FontLoader('Poppins')
      ..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Poppins-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Poppins-Bold.ttf'));
    await fonts.load();
  });
  testWidgets('customer feed loads a published API post and opens that post',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const previewKey = ValueKey('post-overlay-preview');
    await tester.pumpWidget(RepaintBoundary(
        key: previewKey,
        child: MaterialApp(
            home: Scaffold(
                body: HomePostFeed(
                    account: AccountKind.customer,
                    originalBuilder: (_) => const SizedBox(height: 300),
                    loader: () async => [post()])))));
    await tester.pump();
    expect(find.text('Live Shop'), findsOneWidget);
    expect(find.textContaining('Live shop offer'), findsOneWidget);
    final follow = find.byKey(const ValueKey('follow-server-post-1'));
    final imageRect =
        tester.getRect(find.byKey(const ValueKey('open-server-post-1')));
    expect(imageRect.contains(tester.getCenter(follow)), isTrue);
    await tester.tap(follow);
    await tester.pump();
    expect(find.text('Following'), findsOneWidget);
    expect(find.byKey(const ValueKey('detail-server-post-1')), findsNothing);
    await tester.tap(follow);
    await tester.pump();
    await tester.runAsync(() async {
      await precacheImage(const AssetImage('assets/images/add_photo_1.png'),
          tester.element(follow));
    });
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('open-server-post-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('detail-server-post-1')), findsOneWidget);
  });
  testWidgets(
      'publish waits for API success; a failed save keeps preview available for retry',
      (tester) async {
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final result = Completer<Map<String, dynamic>>();
    var calls = 0;
    await tester.pumpWidget(MaterialApp(home: AddPostScreen(publish: (data) {
      calls++;
      expect((data['photos'] as List).length, 3);
      return calls == 1 ? result.future : Future.value(post());
    })));
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await tap('Next    →');
    final category = find.byWidgetPredicate((w) =>
        w is TextField && w.decoration?.hintText == 'Select or type category');
    await tester.ensureVisible(category);
    await tester.enterText(category, 'Fashion');
    await tap('Next    →');
    final publish = find.text('Publish Post');
    await tester.ensureVisible(publish);
    await tester.pumpAndSettle();
    await tester.tap(publish);
    await tester.pump();
    expect(calls, 1);
    expect(find.text('Publishing…'), findsOneWidget);
    expect(find.textContaining('Post Published'), findsNothing);
    result.completeError(Exception('Could not save this post'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not save this post'), findsOneWidget);
    expect(find.text('Publish Post'), findsOneWidget);
    expect(find.textContaining('Post Published'), findsNothing);
    await tap('Publish Post');
    expect(calls, 2);
    expect(find.textContaining('Post Published'), findsOneWidget);
    await tap('View Post');
    expect(find.byKey(const ValueKey('detail-server-post-1')), findsOneWidget);
    expect(find.text('Live Shop'), findsWidgets);
  });
}
