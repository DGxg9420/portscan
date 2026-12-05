import 'package:flutter_test/flutter_test.dart';
import 'package:portscan/core/models/scan_config.dart';
import 'package:portscan/core/models/scan_mode.dart';
import 'package:portscan/core/scan_task.dart';
import 'package:portscan/core/url_expander.dart';

void main() {
  group('UrlExpander', () {
    test('expands {port} over the parsed port list', () {
      const config = ScanConfig(
        target: 'example.com',
        mode: ScanMode.url,
        portsExpression: '80,443',
        urlTemplate: 'https://example.com:{port}/api',
      );
      final urls = UrlExpander.expand(config);
      expect(urls.length, 2);
      expect(urls.first.toString(), 'https://example.com:80/api');
      // Dart normalizes the default HTTPS port (443) away from the string.
      expect(urls.last.toString(), 'https://example.com/api');
      expect(urls.last.port, 443);
    });

    test('keeps a template without placeholder as a single URL', () {
      const config = ScanConfig(
        target: 'example.com',
        mode: ScanMode.url,
        portsExpression: '',
        urlTemplate: 'https://example.com/health',
      );
      final urls = UrlExpander.expand(config);
      expect(urls, hasLength(1));
      expect(urls.single.toString(), 'https://example.com/health');
    });

    test('derives a template from the target', () {
      const config = ScanConfig(
        target: 'example.com',
        mode: ScanMode.url,
        portsExpression: '8080,8443',
        urlTemplate: '',
      );
      final urls = UrlExpander.expand(config);
      expect(urls, hasLength(2));
      expect(urls.first.toString(), 'https://example.com:8080/');
    });

    test('preserves scheme, path and query of the target', () {
      const config = ScanConfig(
        target: 'http://example.com/api?x=1',
        mode: ScanMode.url,
        portsExpression: '8080',
        urlTemplate: '',
      );
      final urls = UrlExpander.expand(config);
      expect(urls.single.toString(), 'http://example.com:8080/api?x=1');
    });

    test('adds https when the template has no scheme', () {
      const config = ScanConfig(
        target: '',
        mode: ScanMode.url,
        portsExpression: '',
        urlTemplate: 'example.com/status',
      );
      expect(
        UrlExpander.effectiveTemplate(config),
        'https://example.com/status',
      );
    });

    test('rejects unsupported schemes', () {
      const config = ScanConfig(
        target: '',
        mode: ScanMode.url,
        portsExpression: '',
        urlTemplate: 'ftp://example.com/file',
      );
      expect(() => UrlExpander.expand(config), throwsA(isA<FormatException>()));
    });

    test('rejects a URL without host', () {
      const config = ScanConfig(
        target: '',
        mode: ScanMode.url,
        portsExpression: '',
        urlTemplate: 'https:///path',
      );
      expect(() => UrlExpander.expand(config), throwsA(isA<FormatException>()));
    });

    test('requires a target when no template is given', () {
      const config = ScanConfig(
        mode: ScanMode.url,
        portsExpression: '80',
        urlTemplate: '',
      );
      expect(() => UrlExpander.expand(config), throwsA(isA<FormatException>()));
    });

    test('counts both-mode tasks', () {
      const config = ScanConfig(
        target: 'example.com',
        mode: ScanMode.both,
        portsExpression: '22,80',
      );
      expect(ScanPlanner.count(config), 4);
      expect(ScanPlanner.build(config).length, 4);
      expect(ScanPlanner.build(config).first.protocol, 'TCP');
      expect(ScanPlanner.build(config).last.protocol, 'UDP');
    });
  });
}
