import 'dart:js_interop';
import 'music_controller.dart';

@JS('localOffersMusic.create')
external _MusicBridge _create(JSFunction changed);

extension type _MusicBridge(JSObject _) implements JSObject {
  external String? get sourceUrl;
  external String? get name;
  external String? get error;
  external bool get playing;
  external bool get busy;
  external double get duration;
  external double get position;
  external JSPromise<JSAny?> pick();
  external JSPromise<JSAny?> toggle();
  external void pause();
  external void seek(double seconds);
  external void clear();
  external void dispose();
}

PostMusicController createPostMusic() => _WebMusic();

class _WebMusic extends PostMusicController {
  @override
  String? get sourceUrl => _bridge.sourceUrl;
  _WebMusic() {
    _bridge = _create((() {
      if (!_disposed) notifyListeners();
    }).toJS);
  }
  late final _MusicBridge _bridge;
  bool _disposed = false;
  @override
  String? get name => _bridge.name;
  @override
  String? get error => _bridge.error;
  @override
  bool get playing => _bridge.playing;
  @override
  bool get busy => _bridge.busy;
  @override
  double get duration => _bridge.duration;
  @override
  double get position => _bridge.position;
  @override
  Future<void> pick() async {
    await _bridge.pick().toDart;
  }

  @override
  Future<void> toggle() async {
    await _bridge.toggle().toDart;
  }

  @override
  void pause() => _bridge.pause();
  @override
  void seek(double seconds) => _bridge.seek(seconds);
  @override
  void clear() => _bridge.clear();
  @override
  void dispose() {
    _disposed = true;
    _bridge.dispose();
    super.dispose();
  }
}
