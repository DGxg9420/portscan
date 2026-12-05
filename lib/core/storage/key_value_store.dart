import 'package:shared_preferences/shared_preferences.dart';

/// Small abstraction so storage can fall back to memory in tests or when the
/// platform plugin is unavailable.
abstract interface class KeyValueStore {
  String? getString(String key);

  Future<void> setString(String key, String value);
}

class PrefsKeyValueStore implements KeyValueStore {
  const PrefsKeyValueStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);
}

class MemoryKeyValueStore implements KeyValueStore {
  final Map<String, String> _values = <String, String>{};

  @override
  String? getString(String key) => _values[key];

  @override
  Future<void> setString(String key, String value) async {
    _values[key] = value;
  }
}
