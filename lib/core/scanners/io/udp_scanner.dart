import 'dart:async';
import 'dart:io';

import '../../models/scan_result.dart';

class UdpScanner {
  const UdpScanner();

  Future<ScanResult> probe({
    required InternetAddress address,
    required String target,
    required int port,
    required int timeoutMs,
  }) async {
    final stopwatch = Stopwatch()..start();
    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? subscription;

    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      final completer = Completer<bool>();

      subscription = socket.listen(
        (event) {
          if (event == RawSocketEvent.read) {
            final datagram = socket?.receive();
            if (datagram != null && !completer.isCompleted) {
              completer.complete(true);
            }
          } else if (event == RawSocketEvent.closed && !completer.isCompleted) {
            completer.complete(false);
          }
        },
        onError: (Object _) {
          if (!completer.isCompleted) completer.complete(false);
        },
        cancelOnError: false,
      );

      socket.send(const <int>[0x00], address, port);

      final responded = await completer.future.timeout(
        Duration(milliseconds: timeoutMs),
        onTimeout: () => false,
      );

      return ScanResult(
        target: target,
        port: port,
        protocol: 'UDP',
        status: responded ? PortStatus.open : PortStatus.openFiltered,
        durationMs: stopwatch.elapsedMilliseconds,
        timestamp: DateTime.now(),
        message: responded ? '收到 UDP 响应' : '无响应（可能开放，也可能被防火墙过滤）',
      );
    } on SocketException catch (error) {
      final text = error.toString().toLowerCase();
      final refused =
          text.contains('refused') ||
          error.osError?.errorCode == 111 ||
          error.osError?.errorCode == 61 ||
          error.osError?.errorCode == 10061;
      return ScanResult(
        target: target,
        port: port,
        protocol: 'UDP',
        status: refused ? PortStatus.closed : PortStatus.error,
        durationMs: stopwatch.elapsedMilliseconds,
        timestamp: DateTime.now(),
        message: refused ? 'ICMP 端口不可达（端口关闭）' : 'UDP 探测失败：${error.message}',
      );
    } finally {
      await subscription?.cancel();
      socket?.close();
    }
  }
}
