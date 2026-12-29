final _values = <String, String>{};
String? readSetting(String key) => _values[key];
void writeSetting(String key, String value) => _values[key] = value;
void removeSetting(String key) => _values.remove(key);
