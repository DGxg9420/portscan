import '../platform_profile.dart';
import '../port_parser.dart';
import 'scan_mode.dart';
import 'scan_preset.dart';

/// Immutable description of one scan job.
///
/// The object is plain Dart (no Flutter / `dart:io` imports) so it can be sent
/// to a background isolate and stored as JSON.
class ScanConfig {
  const ScanConfig({
    this.target = '',
    this.mode = ScanMode.tcp,
    this.portsExpression = '22,80,443',
    this.urlTemplate = '',
    this.httpMethod = 'HEAD',
    this.concurrency = 500,
    this.timeoutMs = 2000,
    this.retries = 1,
    this.insecureTls = false,
    this.followRedirects = false,
    this.preset = ScanPreset.balanced,
  });

  final String target;
  final ScanMode mode;
  final String portsExpression;
  final String urlTemplate;
  final String httpMethod;
  final int concurrency;
  final int timeoutMs;
  final int retries;
  final bool insecureTls;
  final bool followRedirects;
  final ScanPreset preset;

  factory ScanConfig.defaults() {
    const preset = ScanPreset.balanced;
    return ScanConfig(
      // Browsers cannot open raw sockets, so the web build starts in URL mode.
      mode: PlatformProfile.isWeb ? ScanMode.url : ScanMode.tcp,
      concurrency: PlatformProfile.isMobile
          ? preset.mobileConcurrency
          : preset.desktopConcurrency,
      timeoutMs: preset.timeoutMs,
      retries: preset.retries,
    );
  }

  /// Whether this configuration can run on the current platform.
  bool get isSupportedHere => PlatformProfile.supportsMode(mode.name);

  String get trimmedTarget => target.trim();

  bool get hasUrlTemplate => urlTemplate.trim().isNotEmpty;

  bool get templateHasPortPlaceholder => urlTemplate.contains('{port}');

  /// Port list, or an empty list when the expression is empty (URL mode).
  List<int> get parsedPorts {
    final text = portsExpression.trim();
    if (text.isEmpty) return const <int>[];
    return PortParser.parse(text);
  }

  ScanConfig copyWith({
    String? target,
    ScanMode? mode,
    String? portsExpression,
    String? urlTemplate,
    String? httpMethod,
    int? concurrency,
    int? timeoutMs,
    int? retries,
    bool? insecureTls,
    bool? followRedirects,
    ScanPreset? preset,
  }) {
    return ScanConfig(
      target: target ?? this.target,
      mode: mode ?? this.mode,
      portsExpression: portsExpression ?? this.portsExpression,
      urlTemplate: urlTemplate ?? this.urlTemplate,
      httpMethod: httpMethod ?? this.httpMethod,
      concurrency: concurrency ?? this.concurrency,
      timeoutMs: timeoutMs ?? this.timeoutMs,
      retries: retries ?? this.retries,
      insecureTls: insecureTls ?? this.insecureTls,
      followRedirects: followRedirects ?? this.followRedirects,
      preset: preset ?? this.preset,
    );
  }

  /// Applies the concurrency / timeout defaults of [preset] while keeping all
  /// user supplied fields.
  ScanConfig applyPreset(ScanPreset preset) {
    return copyWith(
      preset: preset,
      concurrency: PlatformProfile.isMobile
          ? preset.mobileConcurrency
          : preset.desktopConcurrency,
      timeoutMs: preset.timeoutMs,
      retries: preset.retries,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'target': target,
    'mode': mode.wireName,
    'portsExpression': portsExpression,
    'urlTemplate': urlTemplate,
    'httpMethod': httpMethod,
    'concurrency': concurrency,
    'timeoutMs': timeoutMs,
    'retries': retries,
    'insecureTls': insecureTls,
    'followRedirects': followRedirects,
    'preset': preset.name,
  };

  factory ScanConfig.fromJson(Map<String, Object?> json) {
    return ScanConfig(
      target: (json['target'] as String?) ?? '',
      mode: ScanModeX.fromWire((json['mode'] as String?) ?? 'tcp'),
      portsExpression: (json['portsExpression'] as String?) ?? '22,80,443',
      urlTemplate: (json['urlTemplate'] as String?) ?? '',
      httpMethod: (json['httpMethod'] as String?) ?? 'HEAD',
      concurrency: (json['concurrency'] as num?)?.toInt() ?? 500,
      timeoutMs: (json['timeoutMs'] as num?)?.toInt() ?? 2000,
      retries: (json['retries'] as num?)?.toInt() ?? 1,
      insecureTls: (json['insecureTls'] as bool?) ?? false,
      followRedirects: (json['followRedirects'] as bool?) ?? false,
      preset: ScanPreset.values.firstWhere(
        (value) => value.name == json['preset'],
        orElse: () => ScanPreset.balanced,
      ),
    );
  }

  String get displayTarget {
    if (trimmedTarget.isNotEmpty) return trimmedTarget;
    final template = urlTemplate.trim();
    if (template.isEmpty) return '未指定目标';
    final uri = Uri.tryParse(template.replaceAll('{port}', '443'));
    return uri?.host.isNotEmpty == true ? uri!.host : template;
  }

  String get summaryLine => '$displayTarget · ${mode.label}';

  @override
  String toString() => 'ScanConfig($summaryLine, ports=$portsExpression)';
}
