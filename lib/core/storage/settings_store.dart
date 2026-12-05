import 'dart:convert';

import '../models/app_settings.dart';
import 'key_value_store.dart';

class SettingsStore {
  const SettingsStore(this._store);

  final KeyValueStore _store;
  static const String _key = 'portscan.settings.v1';

  AppSettings load() {
    try {
      final raw = _store.getString(_key);
      if (raw == null || raw.isEmpty) return const AppSettings();
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const AppSettings();
      return AppSettings.fromJson(Map<String, Object?>.from(decoded));
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings settings) async {
    await _store.setString(_key, jsonEncode(settings.toJson()));
  }
}
