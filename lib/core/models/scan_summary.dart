import 'scan_config.dart';
import 'scan_progress.dart';

/// Immutable summary of a finished (or cancelled) scan.
class ScanSummary {
  const ScanSummary({
    required this.config,
    required this.startedAt,
    required this.finishedAt,
    required this.total,
    required this.open,
    required this.openFiltered,
    required this.closed,
    required this.error,
    required this.cancelled,
  });

  final ScanConfig config;
  final DateTime startedAt;
  final DateTime finishedAt;
  final int total;
  final int open;
  final int openFiltered;
  final int closed;
  final int error;
  final bool cancelled;

  Duration get duration => finishedAt.difference(startedAt);

  int get relevant => open + openFiltered + error;

  factory ScanSummary.fromProgress({
    required ScanConfig config,
    required DateTime startedAt,
    required ScanProgress progress,
    required bool cancelled,
  }) {
    return ScanSummary(
      config: config,
      startedAt: startedAt,
      finishedAt: DateTime.now(),
      total: progress.total,
      open: progress.open,
      openFiltered: progress.openFiltered,
      closed: progress.closed,
      error: progress.error,
      cancelled: cancelled,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'config': config.toJson(),
    'startedAt': startedAt.toIso8601String(),
    'finishedAt': finishedAt.toIso8601String(),
    'total': total,
    'open': open,
    'openFiltered': openFiltered,
    'closed': closed,
    'error': error,
    'cancelled': cancelled,
  };

  factory ScanSummary.fromJson(Map<String, Object?> json) {
    return ScanSummary(
      config: ScanConfig.fromJson(
        Map<String, Object?>.from(
          (json['config'] as Map?) ?? const <String, Object?>{},
        ),
      ),
      startedAt:
          DateTime.tryParse((json['startedAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      finishedAt:
          DateTime.tryParse((json['finishedAt'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      total: (json['total'] as num?)?.toInt() ?? 0,
      open: (json['open'] as num?)?.toInt() ?? 0,
      openFiltered: (json['openFiltered'] as num?)?.toInt() ?? 0,
      closed: (json['closed'] as num?)?.toInt() ?? 0,
      error: (json['error'] as num?)?.toInt() ?? 0,
      cancelled: (json['cancelled'] as bool?) ?? false,
    );
  }
}
