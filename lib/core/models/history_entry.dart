import 'scan_config.dart';
import 'scan_summary.dart';

/// A stored scan in the history list.
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.summary,
    required this.resultCount,
  });

  final String id;
  final ScanSummary summary;
  final int resultCount;

  factory HistoryEntry.fromSummary(
    ScanSummary summary, {
    required int resultCount,
  }) {
    return HistoryEntry(
      id:
          '${summary.startedAt.microsecondsSinceEpoch}-'
          '${summary.config.displayTarget.hashCode}',
      summary: summary,
      resultCount: resultCount,
    );
  }

  DateTime get startedAt => summary.startedAt;

  ScanConfig get config => summary.config;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'summary': summary.toJson(),
    'resultCount': resultCount,
  };

  factory HistoryEntry.fromJson(Map<String, Object?> json) {
    return HistoryEntry(
      id: (json['id'] as String?) ?? '',
      summary: ScanSummary.fromJson(
        Map<String, Object?>.from(
          (json['summary'] as Map?) ?? const <String, Object?>{},
        ),
      ),
      resultCount: (json['resultCount'] as num?)?.toInt() ?? 0,
    );
  }
}
