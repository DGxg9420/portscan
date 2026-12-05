/// Connection presets tuned for common environments.
enum ScanPreset { intranet, balanced, publicNetwork }

extension ScanPresetX on ScanPreset {
  String get label => switch (this) {
    ScanPreset.intranet => '内网',
    ScanPreset.balanced => '均衡',
    ScanPreset.publicNetwork => '公网',
  };

  String get description => switch (this) {
    ScanPreset.intranet => '低延迟内网：500ms 超时，较高并发',
    ScanPreset.balanced => '大多数场景：2s 超时，推荐默认值',
    ScanPreset.publicNetwork => '公网 / 高延迟：5s 超时，收敛并发避免限速',
  };

  int get desktopConcurrency => switch (this) {
    ScanPreset.intranet => 800,
    ScanPreset.balanced => 500,
    ScanPreset.publicNetwork => 200,
  };

  int get mobileConcurrency => switch (this) {
    ScanPreset.intranet => 120,
    ScanPreset.balanced => 100,
    ScanPreset.publicNetwork => 60,
  };

  int get timeoutMs => switch (this) {
    ScanPreset.intranet => 500,
    ScanPreset.balanced => 2000,
    ScanPreset.publicNetwork => 5000,
  };

  int get retries => 1;
}
