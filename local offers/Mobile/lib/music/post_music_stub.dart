import 'music_controller.dart';

PostMusicController createPostMusic() => _UnsupportedMusic();

class _UnsupportedMusic extends PostMusicController {
  @override
  String? get name => null;
  @override
  String? error;
  @override
  bool get playing => false;
  @override
  bool get busy => false;
  @override
  double get duration => 0;
  @override
  double get position => 0;
  @override
  Future<void> pick() async {
    error = 'Open the web app to choose music from your device.';
    notifyListeners();
  }

  @override
  Future<void> toggle() async {}
  @override
  void pause() {}
  @override
  void seek(double seconds) {}
  @override
  void clear() {}
}
