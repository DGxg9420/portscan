import 'dart:convert';

import '../models/scan_mode.dart';
import '../models/scan_result.dart';
import '../models/scan_summary.dart';

enum ExportFormat { json, csv, txt }

extension ExportFormatX on ExportFormat {
  String get label => switch (this) {
    ExportFormat.json => 'JSON',
    ExportFormat.csv => 'CSV',
    ExportFormat.txt => 'TXT',
  };

  String get extension => switch (this) {
    ExportFormat.json => 'json',
    ExportFormat.csv => 'csv',
    ExportFormat.txt => 'txt',
  };

  String get mimeType => switch (this) {
    ExportFormat.json => 'application/json',
    ExportFormat.csv => 'text/csv',
    ExportFormat.txt => 'text/plain',
  };
}

class ScanExporter {
  const ScanExporter._();

  static String build({
    required ExportFormat format,
    required ScanSummary summary,
    required List<ScanResult> results,
    DateTime? generatedAt,
  }) {
    final timestamp = generatedAt ?? DateTime.now();
    switch (format) {
      case ExportFormat.json:
        return _json(summary, results, timestamp);
      case ExportFormat.csv:
        return _csv(results);
      case ExportFormat.txt:
        return _txt(summary, results);
    }
  }

  static String fileName(ExportFormat format, ScanSummary summary) {
    final target = summary.config.displayTarget
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final stamp = summary.startedAt
        .toIso8601String()
        .replaceAll(':', '')
        .replaceAll('-', '')
        .replaceAll('T', '-')
        .split('.')
        .first;
    final safeTarget = target.isEmpty ? 'scan' : target;
    return 'portscan-$safeTarget-$stamp.${format.extension}';
  }

  static String _json(
    ScanSummary summary,
    List<ScanResult> results,
    DateTime generatedAt,
  ) {
    final payload = <String, Object?>{
      'app': 'PortScan',
      'schema_version': 1,
      'generated_at': generatedAt.toUtc().toIso8601String(),
      'scan': summary.toJson(),
      'results': results
          .map((result) => result.toJson())
          .toList(growable: false),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static String _csv(List<ScanResult> results) {
    final buffer = StringBuffer()
      // UTF-8 BOM keeps Excel happy with Chinese messages.
      ..write('\uFEFF')
      ..writeln(
        'target,port,protocol,status,http_status,message,duration_ms,timestamp,url',
      );

    for (final result in results) {
      buffer.writeln(
        <String>[
          _escape(result.target),
          result.port.toString(),
          _escape(result.protocol),
          _escape(result.status.code),
          result.httpStatus?.toString() ?? '',
          _escape(result.message ?? ''),
          result.durationMs.toString(),
          result.timestamp.toUtc().toIso8601String(),
          _escape(result.url ?? ''),
        ].join(','),
      );
    }
    return buffer.toString();
  }

  static String _txt(ScanSummary summary, List<ScanResult> results) {
    final buffer = StringBuffer()
      ..writeln('PortScan 扫描报告')
      ..writeln('目标: ${summary.config.displayTarget}')
      ..writeln('模式: ${summary.config.mode.label}')
      ..writeln('开始: ${summary.startedAt.toLocal()}')
      ..writeln('耗时: ${_duration(summary.duration)}')
      ..writeln(
        '汇总: 共 ${summary.total} · 开放 ${summary.open} · '
        '可能开放 ${summary.openFiltered} · 关闭 ${summary.closed} · '
        '错误 ${summary.error}${summary.cancelled ? '（已取消）' : ''}',
      )
      ..writeln('');

    const headerWidth = 10;
    buffer.writeln(
      '${'状态'.padRight(headerWidth)}${'协议'.padRight(8)}'
      '${'端口'.padRight(8)}${'耗时'.padRight(10)}地址 / 说明',
    );
    buffer.writeln('-' * 72);

    for (final result in results) {
      buffer.writeln(
        '${result.status.code.padRight(headerWidth)}'
        '${result.protocol.padRight(8)}'
        '${result.port.toString().padRight(8)}'
        '${'${result.durationMs}ms'.padRight(10)}'
        '${result.url ?? result.target}'
        '${result.message == null ? '' : '  — ${result.message}'}',
      );
    }
    return buffer.toString();
  }

  static String _escape(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  static String _duration(Duration duration) {
    if (duration.inSeconds < 1) return '${duration.inMilliseconds}ms';
    return '${duration.inSeconds}.${(duration.inMilliseconds % 1000) ~/ 100}s';
  }
}
