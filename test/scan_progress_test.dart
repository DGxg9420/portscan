import 'package:flutter_test/flutter_test.dart';
import 'package:portscan/core/models/scan_progress.dart';

void main() {
  group('ScanProgress', () {
    test('computes fraction, rate and ETA', () {
      const progress = ScanProgress(
        total: 100,
        completed: 50,
        open: 10,
        openFiltered: 5,
        closed: 35,
        error: 0,
        elapsed: Duration(seconds: 1),
        finished: false,
      );
      expect(progress.fraction, 0.5);
      expect(progress.remaining, 50);
      expect(progress.rate, closeTo(50, 0.001));
      expect(progress.eta?.inSeconds, closeTo(1, 0.01));
    });

    test('returns null ETA while the rate is unknown', () {
      const progress = ScanProgress(
        total: 100,
        completed: 1,
        open: 0,
        openFiltered: 0,
        closed: 1,
        error: 0,
        elapsed: Duration(milliseconds: 50),
        finished: false,
      );
      expect(progress.eta, isNull);
    });

    test('finished progress has zero ETA', () {
      const progress = ScanProgress(
        total: 10,
        completed: 10,
        open: 1,
        openFiltered: 0,
        closed: 9,
        error: 0,
        elapsed: Duration(seconds: 2),
        finished: true,
      );
      expect(progress.fraction, 1);
      expect(progress.eta, Duration.zero);
      expect(progress.remaining, 0);
    });

    test('serializes counters', () {
      const progress = ScanProgress(
        total: 10,
        completed: 4,
        open: 1,
        openFiltered: 1,
        closed: 2,
        error: 0,
        elapsed: Duration(milliseconds: 500),
        finished: false,
      );
      final restored = ScanProgress.fromJson(progress.toJson());
      expect(restored.total, 10);
      expect(restored.completed, 4);
      expect(restored.elapsed.inMilliseconds, 500);
    });
  });
}
