import 'scan_progress.dart';
import 'scan_result.dart';
import 'scan_summary.dart';

/// Events pushed by a [ScanRunner] to the UI.
sealed class ScanEvent {
  const ScanEvent();
}

class ScanStartedEvent extends ScanEvent {
  const ScanStartedEvent({required this.total});

  final int total;
}

class ScanProgressEvent extends ScanEvent {
  const ScanProgressEvent(this.progress);

  final ScanProgress progress;
}

class ScanResultEvent extends ScanEvent {
  const ScanResultEvent(this.result);

  final ScanResult result;
}

class ScanFinishedEvent extends ScanEvent {
  const ScanFinishedEvent(this.summary);

  final ScanSummary summary;
}

class ScanFailedEvent extends ScanEvent {
  const ScanFailedEvent(this.message);

  final String message;
}

class ScanCancelledEvent extends ScanEvent {
  const ScanCancelledEvent();
}
