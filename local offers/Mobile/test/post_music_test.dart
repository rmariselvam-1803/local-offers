import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_offer_shop/music/music_controller.dart';
import 'package:local_offer_shop/screens/add_post_screen.dart';

class _Music extends PostMusicController {
  @override
  String? name;
  @override
  String? get error => null;
  @override
  bool playing = false;
  @override
  bool get busy => false;
  @override
  double get duration => name == null ? 0 : 30;
  @override
  double position = 0;
  @override
  Future<void> pick() async {
    name = 'My song.mp3';
    notifyListeners();
  }

  @override
  Future<void> toggle() async {
    playing = !playing;
    notifyListeners();
  }

  @override
  void pause() {
    playing = false;
    notifyListeners();
  }

  @override
  void seek(double seconds) {
    position = seconds;
    notifyListeners();
  }

  @override
  void clear() {
    name = null;
    playing = false;
    position = 0;
    notifyListeners();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final fonts = FontLoader('Poppins')
      ..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Poppins-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Poppins-Bold.ttf'));
    await fonts.load();
  });
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('selected music follows photos into preview and can be removed',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final music = _Music();
    await tester.pumpWidget(MaterialApp(home: AddPostScreen(music: music)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Add'));
    expect(find.text('My song.mp3'), findsOneWidget);
    await tap(tester, find.byTooltip('Play music'));
    expect(music.playing, isTrue);
    await tap(tester, find.text('Next    →'));
    expect(music.playing, isFalse);
    final category = find.byWidgetPredicate((w) =>
        w is TextField && w.decoration?.hintText == 'Select or type category');
    await tester.ensureVisible(category);
    await tester.enterText(category, 'Fashion');
    await tap(tester, find.text('Next    →'));
    expect(find.byKey(const ValueKey('preview-music')), findsOneWidget);
    expect(find.text('My song.mp3'), findsOneWidget);
    await tap(tester, find.byTooltip('Play music'));
    expect(music.playing, isTrue);
    await tap(tester, find.text('Back'));
    expect(music.playing, isFalse);
    await tap(tester, find.text('Back'));
    await tap(tester, find.byTooltip('Remove music'));
    expect(music.name, isNull);
    expect(find.text('Choose a song from your device'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
