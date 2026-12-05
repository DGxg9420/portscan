import 'package:flutter_test/flutter_test.dart';
import 'package:portscan/core/models/scan_config.dart';
import 'package:portscan/core/models/scan_mode.dart';
import 'package:portscan/core/models/scan_preset.dart';

void main() {
  group('ScanConfig', () {
    test('round trips through JSON', () {
      const config = ScanConfig(
        target: 'example.com',
        mode: ScanMode.url,
        portsExpression: '443',
        urlTemplate: 'https://example.com:{port}/',
        httpMethod: 'GET',
        concurrency: 42,
        timeoutMs: 4321,
        retries: 3,
        insecureTls: true,
        followRedirects: true,
        preset: ScanPreset.publicNetwork,
      );

      final restored = ScanConfig.fromJson(config.toJson());
      expect(restored.target, config.target);
      expect(restored.mode, config.mode);
      expect(restored.portsExpression, config.portsExpression);
      expect(restored.urlTemplate, config.urlTemplate);
      expect(restored.httpMethod, config.httpMethod);
      expect(restored.concurrency, config.concurrency);
      expect(restored.timeoutMs, config.timeoutMs);
      expect(restored.retries, config.retries);
      expect(restored.insecureTls, config.insecureTls);
      expect(restored.followRedirects, config.followRedirects);
      expect(restored.preset, config.preset);
    });

    test('handles missing JSON fields with defaults', () {
      final config = ScanConfig.fromJson(const <String, Object?>{});
      expect(config.mode, ScanMode.tcp);
      expect(config.concurrency, 500);
      expect(config.preset, ScanPreset.balanced);
    });

    test('applyPreset updates concurrency and timeout', () {
      const config = ScanConfig(target: 'example.com');
      final updated = config.applyPreset(ScanPreset.publicNetwork);
      expect(updated.preset, ScanPreset.publicNetwork);
      expect(updated.timeoutMs, ScanPreset.publicNetwork.timeoutMs);
      expect(
        updated.concurrency,
        greaterThanOrEqualTo(ScanPreset.publicNetwork.mobileConcurrency),
      );
    });

    test('parsedPorts returns an empty list for an empty expression', () {
      const config = ScanConfig(portsExpression: '');
      expect(config.parsedPorts, isEmpty);
    });

    test('displayTarget falls back to the URL host', () {
      const config = ScanConfig(
        target: '',
        urlTemplate: 'https://example.org:{port}/',
      );
      expect(config.displayTarget, 'example.org');
    });

    test('summaryLine includes target and mode', () {
      const config = ScanConfig(target: 'example.com', mode: ScanMode.udp);
      expect(config.summaryLine, contains('example.com'));
      expect(config.summaryLine, contains('UDP'));
    });
  });
}
