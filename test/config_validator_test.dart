import 'package:flutter_test/flutter_test.dart';
import 'package:portscan/core/config_validator.dart';
import 'package:portscan/core/models/scan_config.dart';
import 'package:portscan/core/models/scan_mode.dart';

void main() {
  group('ConfigValidator', () {
    test('accepts a default TCP scan', () {
      const config = ScanConfig(target: 'example.com');
      expect(ConfigValidator.validate(config).isValid, isTrue);
    });

    test('requires a target for socket scans', () {
      const config = ScanConfig(target: '', mode: ScanMode.tcp);
      final result = ConfigValidator.validate(config);
      expect(result.isValid, isFalse);
      expect(result.targetError, isNotNull);
    });

    test('requires ports for socket scans', () {
      const config = ScanConfig(target: 'example.com', portsExpression: '');
      final result = ConfigValidator.validate(config);
      expect(result.isValid, isFalse);
      expect(result.portsError, isNotNull);
    });

    test('accepts a complete URL without a target', () {
      const config = ScanConfig(
        target: '',
        mode: ScanMode.url,
        portsExpression: '',
        urlTemplate: 'https://example.com/health',
      );
      expect(ConfigValidator.validate(config).isValid, isTrue);
    });

    test('accepts a URL template with target and {port}', () {
      const config = ScanConfig(
        target: 'example.com',
        mode: ScanMode.url,
        portsExpression: '443,8443',
        urlTemplate: 'https://example.com:{port}/',
      );
      expect(ConfigValidator.validate(config).isValid, isTrue);
    });

    test('rejects {port} template without ports', () {
      const config = ScanConfig(
        target: 'example.com',
        mode: ScanMode.url,
        portsExpression: '',
        urlTemplate: 'https://example.com:{port}/',
      );
      final result = ConfigValidator.validate(config);
      expect(result.isValid, isFalse);
      expect(result.portsError, isNotNull);
    });

    test('reports invalid port expressions', () {
      const config = ScanConfig(
        target: 'example.com',
        portsExpression: '70000',
      );
      final result = ConfigValidator.validate(config);
      expect(result.isValid, isFalse);
      expect(result.portsError, contains('65535'));
    });

    test('rejects whitespace in the target', () {
      const config = ScanConfig(target: 'example .com');
      final result = ConfigValidator.validate(config);
      expect(result.isValid, isFalse);
      expect(result.targetError, isNotNull);
    });

    test('rejects invalid advanced values', () {
      const config = ScanConfig(target: 'example.com', concurrency: 0);
      final result = ConfigValidator.validate(config);
      expect(result.isValid, isFalse);
      expect(result.advancedError, isNotNull);
    });

    test('reports invalid URL schemes', () {
      const config = ScanConfig(
        target: '',
        mode: ScanMode.url,
        portsExpression: '',
        urlTemplate: 'ftp://example.com/file',
      );
      final result = ConfigValidator.validate(config);
      expect(result.isValid, isFalse);
      expect(result.urlError, isNotNull);
    });
  });
}
