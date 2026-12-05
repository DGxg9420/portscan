import 'dart:convert';

import '../models/history_entry.dart';
import '../models/scan_config.dart';
import 'key_value_store.dart';

/// Persists the scan history and the last used configuration.
class HistoryStore {
  const HistoryStore(this._store);

  final KeyValueStore _store;
  static const String _historyKey = 'portscan.history.v1';
  static const String _lastConfigKey = 'portscan.lastConfig.v1';
  static const int maxEntries = 50;

  List<HistoryEntry> load() {
    try {
      final raw = _store.getString(_historyKey);
      if (raw == null || raw.isEmpty) return <HistoryEntry>[];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <HistoryEntry>[];
      return decoded
          .whereType<Map>()
          .map((item) => HistoryEntry.fromJson(Map<String, Object?>.from(item)))
          .toList(growable: false);
    } catch (_) {
      return <HistoryEntry>[];
    }
  }

  Future<void> save(List<HistoryEntry> entries) async {
    final trimmed = entries.take(maxEntries).toList(growable: false);
    final encoded = jsonEncode(
      trimmed.map((entry) => entry.toJson()).toList(growable: false),
    );
    await _store.setString(_historyKey, encoded);
  }

  ScanConfig? loadLastConfig() {
    try {
      final raw = _store.getString(_lastConfigKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final config = ScanConfig.fromJson(Map<String, Object?>.from(decoded));
      if (config.target.trim().isEmpty && config.urlTemplate.trim().isEmpty) {
        return null;
      }
      return config;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveLastConfig(ScanConfig config) async {
    await _store.setString(_lastConfigKey, jsonEncode(config.toJson()));
  }
}
