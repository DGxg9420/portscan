import 'package:flutter_test/flutter_test.dart';
import 'package:portscan/core/scanners/scan_runner_io.dart';

void main() {
  test('the native scan runner can be constructed and disposed', () {
    final runner = createScanRunner();
    expect(runner, isA<IoScanRunner>());
    runner.dispose();
  });
}
