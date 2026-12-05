/// Result state of a single probe.
enum PortStatus { open, openFiltered, closed, error }

extension PortStatusX on PortStatus {
  String get label => switch (this) {
    PortStatus.open => '开放',
    PortStatus.openFiltered => '可能开放',
    PortStatus.closed => '关闭',
    PortStatus.error => '错误',
  };

  String get code => switch (this) {
    PortStatus.open => 'OPEN',
    PortStatus.openFiltered => 'OPEN|FILTERED',
    PortStatus.closed => 'CLOSED',
    PortStatus.error => 'ERROR',
  };

  /// Closed ports are hidden by default in the result list.
  bool get isRelevant => this != PortStatus.closed;

  static PortStatus fromWire(String value) {
    return PortStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => PortStatus.error,
    );
  }
}

/// One scanned port / URL.
class ScanResult {
  const ScanResult({
    required this.target,
    required this.port,
    required this.protocol,
    required this.status,
    required this.durationMs,
    required this.timestamp,
    this.httpStatus,
    this.message,
    this.url,
  });

  final String target;
  final int port;

  /// `TCP`, `UDP`, `HTTP` or `HTTPS`.
  final String protocol;
  final PortStatus status;
  final int durationMs;
  final DateTime timestamp;
  final int? httpStatus;
  final String? message;
  final String? url;

  bool get isRelevant => status.isRelevant;

  Map<String, Object?> toJson() => <String, Object?>{
    'target': target,
    'port': port,
    'protocol': protocol,
    'status': status.name,
    'durationMs': durationMs,
    'timestamp': timestamp.toIso8601String(),
    if (httpStatus != null) 'httpStatus': httpStatus,
    if (message != null) 'message': message,
    if (url != null) 'url': url,
  };

  factory ScanResult.fromJson(Map<String, Object?> json) {
    return ScanResult(
      target: (json['target'] as String?) ?? '',
      port: (json['port'] as num?)?.toInt() ?? 0,
      protocol: (json['protocol'] as String?) ?? 'TCP',
      status: PortStatusX.fromWire((json['status'] as String?) ?? 'error'),
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      timestamp:
          DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      httpStatus: (json['httpStatus'] as num?)?.toInt(),
      message: json['message'] as String?,
      url: json['url'] as String?,
    );
  }

  @override
  String toString() => '$protocol $port ${status.code}';
}
