import 'dart:async';
import 'dart:io';

import '../../models/scan_result.dart';
import '../../net/error_classifier.dart';

class TcpScanner {
  const TcpScanner();

  Future<ScanResult> probe({
    required InternetAddress address,
    required String target,
    required int port,
    required int timeoutMs,
    required int retries,
  }) async {
    final stopwatch = Stopwatch()..start();
    Object? lastError;
    var attempts = 0;

    for (var attempt = 0; attempt <= retries; attempt++) {
      attempts = attempt + 1;
      try {
        final socket = await Socket.connect(
          address,
          port,
          timeout: Duration(milliseconds: timeoutMs),
        );
        socket.destroy();
        return ScanResult(
          target: target,
          port: port,
          protocol: 'TCP',
          status: PortStatus.open,
          durationMs: stopwatch.elapsedMilliseconds,
          timestamp: DateTime.now(),
          message: 'TCP 握手成功',
        );
      } on SocketException catch (error) {
        lastError = error;
        // A refusal is a definitive answer; retrying only wastes time.
        if (classifyNetworkError(error).status == PortStatus.closed) {
          break;
        }
      } on TimeoutException catch (error) {
        lastError = error;
      }

      if (attempt < retries) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
    }

    final classification = classifyNetworkError(lastError);
    return ScanResult(
      target: target,
      port: port,
      protocol: 'TCP',
      status: classification.status,
      durationMs: stopwatch.elapsedMilliseconds,
      timestamp: DateTime.now(),
      message: attempts > 1
          ? '${classification.message}（已重试 ${attempts - 1} 次）'
          : classification.message,
    );
  }
}
