import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:portscan/core/export/exporter.dart';
import 'package:portscan/core/models/scan_config.dart';
import 'package:portscan/core/models/scan_result.dart';
import 'package:portscan/core/models/scan_summary.dart';

void main() {
  final startedAt = DateTime(2026, 1, 2, 3, 4, 5);
  const config = ScanConfig(target: 'example.com', portsExpression: '80,443');
  final summary = ScanSummary(
    config: config,
    startedAt: startedAt,
    finishedAt: startedAt.add(const Duration(seconds: 2)),
    total: 2,
    open: 1,
    openFiltered: 1,
    closed: 0,
    error: 0,
    cancelled: false,
  );
  final results = <ScanResult>[
    ScanResult(
      target: 'example.com',
      port: 80,
      protocol: 'TCP',
      status: PortStatus.open,
      durationMs: 12,
      timestamp: startedAt,
      message: 'TCP 握手成功',
    ),
    ScanResult(
      target: 'example.com',
      port: 443,
      protocol: 'HTTPS',
      status: PortStatus.openFiltered,
      durationMs: 5000,
      timestamp: startedAt,
      message: '超时，"可能"被过滤',
      url: 'https://example.com:443/',
    ),
  ];

  group('ScanExporter', () {
    test('exports valid JSON with metadata', () {
      final text = ScanExporter.build(
        format: ExportFormat.json,
        summary: summary,
        results: results,
        generatedAt: startedAt,
      );
      final decoded = jsonDecode(text) as Map<String, dynamic>;
      expect(decoded['app'], 'PortScan');
      expect(decoded['schema_version'], 1);
      expect((decoded['results'] as List<dynamic>), hasLength(2));
      final scan = decoded['scan'] as Map<String, dynamic>;
      expect(scan['total'], 2);
      expect((scan['config'] as Map<String, dynamic>)['target'], 'example.com');
    });

    test('exports CSV with BOM, header and escaping', () {
      final text = ScanExporter.build(
        format: ExportFormat.csv,
        summary: summary,
        results: results,
      );
      expect(text.startsWith('\uFEFF'), isTrue);
      final lines = text.split('\n');
      expect(lines.first, contains('target,port,protocol,status'));
      expect(text, contains('"超时，""可能""被过滤"'));
      expect(text, contains('HTTPS'));
      expect(text.split('\n').where((line) => line.isNotEmpty), hasLength(3));
    });

    test('exports a readable TXT report', () {
      final text = ScanExporter.build(
        format: ExportFormat.txt,
        summary: summary,
        results: results,
      );
      expect(text, contains('PortScan 扫描报告'));
      expect(text, contains('example.com'));
      expect(text, contains('OPEN'));
      expect(text, contains('OPEN|FILTERED'));
      expect(text, contains('2.0s'));
    });

    test('builds a safe file name', () {
      final name = ScanExporter.fileName(ExportFormat.csv, summary);
      expect(name, startsWith('portscan-example.com-'));
      expect(name, endsWith('.csv'));
      expect(name, isNot(contains(':')));
    });

    test('sanitizes weird targets in file names', () {
      final weirdSummary = ScanSummary(
        config: const ScanConfig(target: 'https://例子.com/a b?q=1'),
        startedAt: startedAt,
        finishedAt: startedAt,
        total: 0,
        open: 0,
        openFiltered: 0,
        closed: 0,
        error: 0,
        cancelled: true,
      );
      final name = ScanExporter.fileName(ExportFormat.json, weirdSummary);
      expect(name, startsWith('portscan-'));
      expect(name, isNot(contains('/')));
      expect(name, isNot(contains(' ')));
    });
  });
}
