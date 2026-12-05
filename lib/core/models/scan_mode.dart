/// Scan modes supported by the application.
enum ScanMode { tcp, udp, both, url }

extension ScanModeX on ScanMode {
  String get label => switch (this) {
    ScanMode.tcp => 'TCP',
    ScanMode.udp => 'UDP',
    ScanMode.both => 'TCP + UDP',
    ScanMode.url => 'URL 探测',
  };

  String get description => switch (this) {
    ScanMode.tcp => '完整 TCP 三次握手，判断端口是否开放',
    ScanMode.udp => '发送 UDP 探测包，无响应标记为“可能开放”',
    ScanMode.both => '同一批端口同时进行 TCP 与 UDP 探测',
    ScanMode.url => '发起真实 HTTP(S) 请求，准确性最高（推荐）',
  };

  /// Whether the mode needs raw socket access (unavailable in browsers).
  bool get requiresSockets => this != ScanMode.url;

  /// Wire name used in JSON / history entries.
  String get wireName => name;

  static ScanMode fromWire(String value) {
    return ScanMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => ScanMode.tcp,
    );
  }
}
