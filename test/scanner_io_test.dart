import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:portscan/core/models/scan_config.dart';
import 'package:portscan/core/models/scan_event.dart';
import 'package:portscan/core/models/scan_result.dart';
import 'package:portscan/core/scanners/io/tcp_scanner.dart';
import 'package:portscan/core/scanners/io/udp_scanner.dart';
import 'package:portscan/core/scanners/io/url_prober.dart';
import 'package:portscan/core/scanners/scan_runner.dart';

void main() {
  group('TcpScanner', () {
    test('reports an open port and a closed port', () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = server.port;
      final subscription = server.listen((socket) => socket.destroy());
      const scanner = TcpScanner();

      final open = await scanner.probe(
        address: InternetAddress.loopbackIPv4,
        target: '127.0.0.1',
        port: port,
        timeoutMs: 2000,
        retries: 0,
      );
      expect(open.status, PortStatus.open);
      expect(open.protocol, 'TCP');

      await subscription.cancel();
      await server.close();

      final closed = await scanner.probe(
        address: InternetAddress.loopbackIPv4,
        target: '127.0.0.1',
        port: port,
        timeoutMs: 2000,
        retries: 0,
      );
      expect(closed.status, PortStatus.closed);
    });
  });

  group('UdpScanner', () {
    test('marks an unanswered probe as open|filtered', () async {
      // A bound-but-silent UDP port must not be reported as definitively open.
      final socket = await RawDatagramSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      final port = socket.port;
      const scanner = UdpScanner();

      final result = await scanner.probe(
        address: InternetAddress.loopbackIPv4,
        target: '127.0.0.1',
        port: port,
        timeoutMs: 200,
      );
      expect(result.status, PortStatus.openFiltered);
      expect(result.message, contains('无响应'));

      socket.close();
    });

    test('reports a responding UDP service as open', () async {
      final socket = await RawDatagramSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      final port = socket.port;
      socket.listen((event) {
        if (event == RawSocketEvent.read) {
          final datagram = socket.receive();
          if (datagram != null) {
            socket.send(const <int>[0x01], datagram.address, datagram.port);
          }
        }
      });
      const scanner = UdpScanner();

      final result = await scanner.probe(
        address: InternetAddress.loopbackIPv4,
        target: '127.0.0.1',
        port: port,
        timeoutMs: 2000,
      );
      expect(result.status, PortStatus.open);
      expect(result.message, contains('收到'));

      socket.close();
    });
  });

  group('UrlProber', () {
    test('reports HTTP 200 as open and keeps the status code', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        request.response
          ..statusCode = HttpStatus.ok
          ..write('ok');
        request.response.close();
      });
      const config = ScanConfig(timeoutMs: 3000);
      final prober = UrlProber(config);

      final result = await prober.probe(
        Uri.parse('http://127.0.0.1:${server.port}/health'),
        config,
      );
      expect(result.status, PortStatus.open);
      expect(result.httpStatus, 200);
      expect(result.protocol, 'HTTP');

      prober.close();
      await server.close(force: true);
    });

    test('reports a 404 as a reachable open service', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        request.response.statusCode = HttpStatus.notFound;
        request.response.close();
      });
      const config = ScanConfig(timeoutMs: 3000);
      final prober = UrlProber(config);

      final result = await prober.probe(
        Uri.parse('http://127.0.0.1:${server.port}/missing'),
        config,
      );
      expect(result.status, PortStatus.open);
      expect(result.httpStatus, 404);

      prober.close();
      await server.close(force: true);
    });
  });

  group('IoScanRunner', () {
    test(
      'runs a scan in an isolate and streams progress and results',
      () async {
        final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
        final subscription = server.listen((socket) => socket.destroy());
        final config = ScanConfig(
          target: '127.0.0.1',
          portsExpression: '${server.port}',
          concurrency: 1,
          timeoutMs: 3000,
          retries: 0,
        );
        final runner = createScanRunner();

        final events = await runner
            .scan(config)
            .toList()
            .timeout(const Duration(seconds: 20));

        final started = events.whereType<ScanStartedEvent>().single;
        expect(started.total, 1);
        final result = events.whereType<ScanResultEvent>().single.result;
        expect(result.status, PortStatus.open);
        final finished = events.whereType<ScanFinishedEvent>().single;
        expect(finished.summary.total, 1);
        expect(finished.summary.open, 1);
        expect(finished.summary.cancelled, isFalse);

        runner.dispose();
        await subscription.cancel();
        await server.close();
      },
    );
  });
}
