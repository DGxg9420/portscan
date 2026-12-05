/// Live progress counters pushed from the scan isolate.
class ScanProgress {
  const ScanProgress({
    required this.total,
    required this.completed,
    required this.open,
    required this.openFiltered,
    required this.closed,
    required this.error,
    required this.elapsed,
    required this.finished,
  });

  final int total;
  final int completed;
  final int open;
  final int openFiltered;
  final int closed;
  final int error;
  final Duration elapsed;
  final bool finished;

  int get remaining => (total - completed).clamp(0, total);

  double get fraction => total <= 0 ? 0 : (completed / total).clamp(0, 1);

  /// Probes per second, computed since the scan started.
  double get rate {
    final seconds = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    if (seconds <= 0.15) return 0;
    return completed / seconds;
  }

  /// Estimated time to finish, or `null` while the rate is still unknown.
  Duration? get eta {
    final currentRate = rate;
    if (finished) return Duration.zero;
    if (currentRate <= 0) return null;
    final seconds = remaining / currentRate;
    return Duration(milliseconds: (seconds * 1000).round());
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'total': total,
    'completed': completed,
    'open': open,
    'openFiltered': openFiltered,
    'closed': closed,
    'error': error,
    'elapsedMs': elapsed.inMilliseconds,
    'finished': finished,
  };

  factory ScanProgress.fromJson(Map<String, Object?> json) {
    return ScanProgress(
      total: (json['total'] as num?)?.toInt() ?? 0,
      completed: (json['completed'] as num?)?.toInt() ?? 0,
      open: (json['open'] as num?)?.toInt() ?? 0,
      openFiltered: (json['openFiltered'] as num?)?.toInt() ?? 0,
      closed: (json['closed'] as num?)?.toInt() ?? 0,
      error: (json['error'] as num?)?.toInt() ?? 0,
      elapsed: Duration(
        milliseconds: (json['elapsedMs'] as num?)?.toInt() ?? 0,
      ),
      finished: (json['finished'] as bool?) ?? false,
    );
  }
}
