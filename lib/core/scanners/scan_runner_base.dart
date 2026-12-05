import '../models/scan_config.dart';
import '../models/scan_event.dart';

/// Platform independent scan backend.
abstract interface class ScanRunner {
  /// Starts a scan and emits [ScanEvent]s.
  Stream<ScanEvent> scan(ScanConfig config);

  /// Stops the current scan as soon as possible.
  void cancel();

  void dispose();
}
