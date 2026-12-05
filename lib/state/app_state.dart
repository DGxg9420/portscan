import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config_validator.dart';
import '../core/export/exporter.dart';
import '../core/export/export_sink.dart';
import '../core/models/app_settings.dart';
import '../core/models/history_entry.dart';
import '../core/models/scan_config.dart';
import '../core/models/scan_event.dart';
import '../core/models/scan_progress.dart';
import '../core/models/scan_result.dart';
import '../core/models/scan_summary.dart';
import '../core/scan_task.dart';
import '../core/scanners/scan_runner.dart';
import '../core/storage/history_store.dart';
import '../core/storage/key_value_store.dart';
import '../core/storage/settings_store.dart';

enum ScanRunStatus { idle, running, finished, cancelled, failed }

/// Single source of truth for the whole application.
class AppState extends ChangeNotifier {
  AppSettings settings = const AppSettings();
  List<HistoryEntry> history = <HistoryEntry>[];
  ScanConfig config = ScanConfig.defaults();
  List<ScanResult> results = <ScanResult>[];
  ScanProgress? progress;
  ScanSummary? summary;
  ScanRunStatus status = ScanRunStatus.idle;
  String? errorMessage;
  String? formError;
  bool ready = false;

  /// Incremented when the configuration is replaced from outside the form
  /// (example library / history), so the form can refresh its text fields.
  int configRevision = 0;

  final ExportWriter _exportWriter = createExportWriter();
  late HistoryStore _historyStore;
  late SettingsStore _settingsStore;

  ScanRunner? _runner;
  StreamSubscription<ScanEvent>? _subscription;
  DateTime? _startedAt;
  Timer? _notifyTimer;

  bool get isRunning => status == ScanRunStatus.running;

  bool get hasResults => results.isNotEmpty;

  bool get isSupportedHere => config.isSupportedHere;

  int get taskCount => ScanPlanner.count(config);

  ConfigValidation get validation => ConfigValidator.validate(config);

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _historyStore = HistoryStore(PrefsKeyValueStore(prefs));
      _settingsStore = SettingsStore(PrefsKeyValueStore(prefs));
      settings = _settingsStore.load();
      history = _historyStore.load();
      config = ScanConfig.defaults().applyPreset(settings.defaultPreset);
      if (settings.rememberLastConfig) {
        final last = _historyStore.loadLastConfig();
        if (last != null) config = last;
      }
    } catch (_) {
      // Storage is optional; the app still works in memory.
      final memory = MemoryKeyValueStore();
      _historyStore = HistoryStore(memory);
      _settingsStore = SettingsStore(memory);
    }
    ready = true;
    notifyListeners();
  }

  void updateConfig(ScanConfig value) {
    config = value;
    if (status == ScanRunStatus.failed) {
      errorMessage = null;
      status = ScanRunStatus.idle;
    }
    notifyListeners();
  }

  void updateSettings(AppSettings value) {
    settings = value;
    unawaited(_settingsStore.save(value));
    notifyListeners();
  }

  void acceptDisclaimer() {
    if (settings.disclaimerAccepted) return;
    updateSettings(settings.copyWith(disclaimerAccepted: true));
  }

  Future<void> startScan() async {
    if (isRunning) return;

    final validationResult = validation;
    if (!validationResult.isValid) {
      formError = validationResult.firstError;
      notifyListeners();
      return;
    }

    formError = null;
    errorMessage = null;
    summary = null;
    results = <ScanResult>[];
    progress = null;
    status = ScanRunStatus.running;
    _startedAt = DateTime.now();
    notifyListeners();

    unawaited(_historyStore.saveLastConfig(config));

    _runner?.dispose();
    final runner = createScanRunner();
    _runner = runner;

    _subscription = runner
        .scan(config)
        .listen(
          _onEvent,
          onError: (Object error) {
            _fail('扫描失败：$error');
          },
          onDone: () {
            if (status == ScanRunStatus.running) {
              _finalizeCancelled();
            }
          },
        );
  }

  void cancelScan() {
    if (!isRunning) return;
    _runner?.cancel();
    _finalizeCancelled();
  }

  void _onEvent(ScanEvent event) {
    switch (event) {
      case ScanStartedEvent(:final total):
        progress = ScanProgress(
          total: total,
          completed: 0,
          open: 0,
          openFiltered: 0,
          closed: 0,
          error: 0,
          elapsed: Duration.zero,
          finished: false,
        );
        _notifyNow();
      case ScanProgressEvent(:final progress):
        this.progress = progress;
        _notifySoon();
      case ScanResultEvent(:final result):
        results.add(result);
        _notifySoon();
      case ScanFinishedEvent(:final summary):
        this.summary = summary;
        status = summary.cancelled
            ? ScanRunStatus.cancelled
            : ScanRunStatus.finished;
        progress = ScanProgress(
          total: summary.total,
          completed: summary.total,
          open: summary.open,
          openFiltered: summary.openFiltered,
          closed: summary.closed,
          error: summary.error,
          elapsed: summary.duration,
          finished: true,
        );
        _recordHistory(summary);
        _cleanup();
        _notifyNow();
      case ScanFailedEvent(:final message):
        _fail(message);
      case ScanCancelledEvent():
        _finalizeCancelled();
    }
  }

  void _fail(String message) {
    if (status == ScanRunStatus.finished ||
        status == ScanRunStatus.cancelled ||
        status == ScanRunStatus.failed) {
      return;
    }
    errorMessage = message;
    status = ScanRunStatus.failed;
    final current = _buildSummary(cancelled: true);
    if (results.isNotEmpty) {
      summary = current;
      _recordHistory(current);
    }
    _cleanup();
    _notifyNow();
  }

  void _finalizeCancelled() {
    if (!isRunning) return;
    final cancelled = _buildSummary(cancelled: true);
    summary = cancelled;
    status = ScanRunStatus.cancelled;
    if (results.isNotEmpty) {
      _recordHistory(cancelled);
    }
    _cleanup();
    _notifyNow();
  }

  ScanSummary _buildSummary({required bool cancelled}) {
    var open = 0;
    var openFiltered = 0;
    var closed = 0;
    var error = 0;
    for (final result in results) {
      switch (result.status) {
        case PortStatus.open:
          open++;
        case PortStatus.openFiltered:
          openFiltered++;
        case PortStatus.closed:
          closed++;
        case PortStatus.error:
          error++;
      }
    }

    final now = DateTime.now();
    return ScanSummary(
      config: config,
      startedAt: _startedAt ?? now,
      finishedAt: now,
      total: progress?.total ?? results.length,
      open: open,
      openFiltered: openFiltered,
      closed: closed,
      error: error,
      cancelled: cancelled,
    );
  }

  void _recordHistory(ScanSummary scanSummary) {
    final entry = HistoryEntry.fromSummary(
      scanSummary,
      resultCount: results.length,
    );
    history = <HistoryEntry>[
      entry,
      ...history,
    ].take(HistoryStore.maxEntries).toList();
    unawaited(_historyStore.save(history));
  }

  void _cleanup() {
    _notifyTimer?.cancel();
    _notifyTimer = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
    _runner?.dispose();
    _runner = null;
  }

  void _notifySoon() {
    if (_notifyTimer?.isActive ?? false) return;
    _notifyTimer = Timer(const Duration(milliseconds: 120), () {
      _notifyTimer = null;
      notifyListeners();
    });
  }

  void _notifyNow() {
    _notifyTimer?.cancel();
    _notifyTimer = null;
    notifyListeners();
  }

  Future<String?> export(ExportFormat format) async {
    final scanSummary = summary;
    if (scanSummary == null) return null;
    final content = ScanExporter.build(
      format: format,
      summary: scanSummary,
      results: results,
    );
    final fileName = ScanExporter.fileName(format, scanSummary);
    return _exportWriter.save(
      fileName: fileName,
      content: content,
      mimeType: format.mimeType,
    );
  }

  void clearResults() {
    if (isRunning) return;
    results = <ScanResult>[];
    summary = null;
    progress = null;
    errorMessage = null;
    formError = null;
    status = ScanRunStatus.idle;
    notifyListeners();
  }

  void loadConfig(ScanConfig value, {bool clearResults = true}) {
    if (isRunning) return;
    config = value;
    configRevision++;
    if (clearResults) {
      results = <ScanResult>[];
      summary = null;
      progress = null;
      errorMessage = null;
      status = ScanRunStatus.idle;
    }
    notifyListeners();
  }

  Future<void> deleteHistory(String id) async {
    history = history.where((entry) => entry.id != id).toList();
    await _historyStore.save(history);
    notifyListeners();
  }

  Future<void> clearHistory() async {
    history = <HistoryEntry>[];
    await _historyStore.save(history);
    notifyListeners();
  }

  Future<void> resetSettings() async {
    settings = const AppSettings(disclaimerAccepted: true);
    await _settingsStore.save(settings);
    notifyListeners();
  }

  @override
  void dispose() {
    _notifyTimer?.cancel();
    _subscription?.cancel();
    _runner?.dispose();
    super.dispose();
  }
}
