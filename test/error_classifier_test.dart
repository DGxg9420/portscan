import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:portscan/core/models/scan_result.dart';
import 'package:portscan/core/net/error_classifier.dart';

void main() {
  group('classifyNetworkError', () {
    test('maps a refused connection to closed', () {
      final result = classifyNetworkError(
        const SocketException(
          'Connection refused',
          osError: OSError('Connection refused', 111),
        ),
      );
      expect(result.status, PortStatus.closed);
      expect(result.message, contains('拒绝'));
    });

    test('maps a timeout to open|filtered', () {
      final result = classifyNetworkError(TimeoutException('timed out'));
      expect(result.status, PortStatus.openFiltered);
      expect(result.message, contains('超时'));
    });

    test('maps DNS failures to error', () {
      final result = classifyNetworkError(
        const SocketException('Failed host lookup: example.invalid'),
      );
      expect(result.status, PortStatus.error);
      expect(result.message, contains('域名解析失败'));
    });

    test('maps TLS wrong version to a protocol mismatch hint', () {
      final result = classifyNetworkError(
        const HandshakeException('WRONG_VERSION_NUMBER'),
      );
      expect(result.status, PortStatus.error);
      expect(result.message, contains('协议不匹配'));
    });

    test('maps certificate errors to a TLS hint', () {
      final result = classifyNetworkError(
        const HandshakeException('CERTIFICATE_VERIFY_FAILED'),
      );
      expect(result.status, PortStatus.error);
      expect(result.message, contains('证书'));
    });

    test('maps unknown errors to error', () {
      final result = classifyNetworkError(StateError('boom'));
      expect(result.status, PortStatus.error);
      expect(result.message, contains('探测失败'));
    });

    test('treats null as open|filtered', () {
      final result = classifyNetworkError(null);
      expect(result.status, PortStatus.openFiltered);
    });
  });
}
