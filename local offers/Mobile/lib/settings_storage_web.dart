import 'dart:js_interop';

@JS('window.localStorage.getItem')
external JSString? _read(JSString key);
@JS('window.localStorage.setItem')
external void _write(JSString key, JSString value);
@JS('window.localStorage.removeItem')
external void _remove(JSString key);

String? readSetting(String key) => _read(key.toJS)?.toDart;
void writeSetting(String key, String value) => _write(key.toJS, value.toJS);
void removeSetting(String key) => _remove(key.toJS);
