import 'dart:async';

import '../models/scan_config.dart';
import '../models/scan_event.dart';
import 'scan_runner_base.dart';

export 'scan_runner_base.dart';

ScanRunner createScanRunner() => StubScanRunner();

/// Fallback used on exotic targets that are neither IO nor web.
class StubScanRunner implements ScanRunner {
  @override
  Stream<ScanEvent> scan(ScanConfig config) {
    return Stream<ScanEvent>.fromIterable(<ScanEvent>[
      const ScanFailedEvent('当前平台暂不支持网络扫描'),
    ]);
  }

  @override
  void cancel() {}

  @override
  void dispose() {}
}
