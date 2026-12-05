import 'models/scan_config.dart';
import 'models/scan_mode.dart';
import 'port_parser.dart';

/// Expands the URL template / `{port}` placeholder into concrete URLs.
class UrlExpander {
  const UrlExpander._();

  /// Returns the template that will actually be used.
  ///
  /// When no URL template is given the target is converted into
  /// `scheme://host:{port}/path`.
  static String effectiveTemplate(ScanConfig config) {
    final raw = config.urlTemplate.trim();
    if (raw.isNotEmpty) {
      return raw.contains('://') ? raw : 'https://$raw';
    }

    final target = config.trimmedTarget;
    if (target.isEmpty) {
      throw const FormatException('请输入目标域名/IP，或填写完整的 URL 模板');
    }

    final parsed = Uri.tryParse(
      target.contains('://') ? target : 'https://$target',
    );
    if (parsed == null || parsed.host.isEmpty) {
      throw FormatException('无法解析目标 “$target”');
    }

    final scheme = parsed.scheme == 'http' ? 'http' : 'https';
    final path = parsed.path.isEmpty ? '/' : parsed.path;
    final query = parsed.hasQuery ? '?${parsed.query}' : '';
    return '$scheme://${parsed.host}:{port}$path$query';
  }

  /// Expands [ScanConfig] to a list of URLs.
  ///
  /// Throws [FormatException] for invalid templates or port expressions.
  static List<Uri> expand(ScanConfig config) {
    final template = effectiveTemplate(config);
    final hasPlaceholder = template.contains('{port}');

    if (!hasPlaceholder) {
      final uri = _validate(template);
      return <Uri>[uri];
    }

    final ports = PortParser.parse(config.portsExpression);
    return ports
        .map<Uri>((port) {
          return _validate(template.replaceAll('{port}', '$port'));
        })
        .toList(growable: false);
  }

  static Uri _validate(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) {
      throw FormatException('URL 格式错误：$value');
    }
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      throw FormatException('仅支持 http / https：$value');
    }
    if (uri.port < 1 || uri.port > 65535) {
      throw FormatException('URL 端口超出范围：$value');
    }
    return uri;
  }

  /// Number of network tasks for a configuration (used for the UI preview).
  static int taskCount(ScanConfig config) {
    try {
      switch (config.mode) {
        case ScanMode.tcp:
        case ScanMode.udp:
          return config.parsedPorts.length;
        case ScanMode.both:
          return config.parsedPorts.length * 2;
        case ScanMode.url:
          return expand(config).length;
      }
    } catch (_) {
      return 0;
    }
  }
}
