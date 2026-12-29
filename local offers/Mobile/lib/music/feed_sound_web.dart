import 'dart:js_interop';

@JS('localOffersFeedSound.create')
external _Sound _create(JSFunction onError, String sourceUrl);

extension type _Sound(JSObject _) implements JSObject {
  external void update(bool active, bool muted);
  external void dispose();
}

class FeedSound {
  FeedSound(void Function(String) onError, {String? sourceUrl})
      : _sound = _create(onError.toJS, sourceUrl ?? '');
  final _Sound _sound;
  void update(bool active, bool muted) => _sound.update(active, muted);
  void dispose() => _sound.dispose();
}
