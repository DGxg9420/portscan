import 'dart:async';
import 'dart:io';

import '../../models/scan_config.dart';
import '../../models/scan_result.dart';
import '../../net/error_classifier.dart';

/// Probes a URL with a real HTTP(S) request and keeps only the response head.
class UrlProber {
  UrlProber(ScanConfig config, {HttpClient? client})
    : _client = client ?? _buildClient(config);

  final HttpClient _client;

  static HttpClient _buildClient(ScanConfig config) {
    final client = HttpClient()
      ..connectionTimeout = Duration(milliseconds: config.timeoutMs)
      ..idleTimeout = const Duration(seconds: 5)
      ..maxConnectionsPerHost = config.concurrency.clamp(1, 256).toInt();

    if (config.insecureTls) {
      client.badCertificateCallback = (
        X509Certificate certificate,
        String host,
        int port,
      ) => true;
    }
    return client;
  }

  Future<ScanResult> probe(Uri uri, ScanConfig config) async {
    final stopwatch = Stopwatch()..start();
    final timeout = Duration(milliseconds: config.timeoutMs);
    Socket? detached;

    try {
      final request = await _client
          .openUrl(config.httpMethod.toUpperCase(), uri)
          .timeout(timeout);

      request.followRedirects = config.followRedirects;
      request.persistentConnection = false;
      request.headers
        ..set(
          HttpHeaders.userAgentHeader,
          'PortScan/1.0 (Flutter; +https://github.com/DGxg9420/portscan)',
        )
        ..set(HttpHeaders.acceptHeader, '*/*');

      final response = await request.close().timeout(timeout);
      final statusCode = response.statusCode;
      final reason = response.reasonPhrase;

      // Read the headers only: detach and destroy instead of downloading the
      // body. This keeps scans fast and bandwidth friendly.
      try {
        detached = await response.detachSocket().timeout(timeout);
      } catch (_) {
        // Some responses cannot be detached (e.g. already closed); the status
        // code is still a valid result.
      }

      return ScanResult(
        target: uri.host,
        port: uri.port,
        protocol: uri.scheme.toUpperCase(),
        status: PortStatus.open,
        httpStatus: statusCode,
        durationMs: stopwatch.elapsedMilliseconds,
        timestamp: DateTime.now(),
        message: 'HTTP $statusCode${reason.isEmpty ? '' : ' $reason'}',
        url: uri.toString(),
      );
    } catch (error) {
      final classification = classifyNetworkError(error);
      return ScanResult(
        target: uri.host,
        port: uri.port,
        protocol: uri.scheme.toUpperCase(),
        status: classification.status,
        durationMs: stopwatch.elapsedMilliseconds,
        timestamp: DateTime.now(),
        message: classification.message,
        url: uri.toString(),
      );
    } finally {
      detached?.destroy();
    }
  }

  void close() => _client.close(force: true);
}
