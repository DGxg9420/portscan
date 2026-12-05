import 'dart:async';
import 'dart:isolate';

import '../models/scan_config.dart';
import '../models/scan_event.dart';
import 'scan_runner_base.dart';
import 'io/scan_worker.dart';

export 'scan_runner_base.dart';

ScanRunner createScanRunner() => IoScanRunner();

/// Runs the whole scan inside a dedicated isolate so the Flutter UI thread
/// never blocks, even with thousands of concurrent sockets.
class IoScanRunner implements ScanRunner {
  StreamController<ScanEvent>? _controller;
  ReceivePort? _receivePort;
  Isolate? _isolate;
  bool _cancelled = false;

  @override
  Stream<ScanEvent> scan(ScanConfig config) {
    cancel();

    final controller = StreamController<ScanEvent>();
    _controller = controller;
    _cancelled = false;

    final receivePort = ReceivePort();
    _receivePort = receivePort;

    receivePort.listen((Object? message) {
      if (message is! ScanEvent) return;
      if (!controller.isClosed) controller.add(message);
      if (message is ScanFinishedEvent ||
          message is ScanFailedEvent ||
          message is ScanCancelledEvent) {
        _finish();
      }
    });

    Isolate.spawn(scanIsolateEntry, <Object?>[receivePort.sendPort, config])
        .then((isolate) {
          _isolate = isolate;
          if (_cancelled) {
            isolate.kill(priority: Isolate.immediate);
          }
        })
        .catchError((Object error) {
          if (!controller.isClosed) {
            controller.add(ScanFailedEvent('无法启动扫描线程：$error'));
          }
          _finish();
          return null;
        });

    return controller.stream;
  }

  @override
  void cancel() {
    _cancelled = true;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    final controller = _controller;
    if (controller != null && !controller.isClosed) {
      controller.add(const ScanCancelledEvent());
    }
    _finish();
  }

  void _finish() {
    final controller = _controller;
    _controller = null;
    _receivePort?.close();
    _receivePort = null;
    if (controller != null && !controller.isClosed) {
      controller.close();
    }
  }

  @override
  void dispose() => cancel();
}
