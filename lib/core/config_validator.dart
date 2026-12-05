import 'port_parser.dart';
import 'url_expander.dart';
import 'models/scan_config.dart';
import 'models/scan_mode.dart';

/// Field level validation result used by the scan form.
class ConfigValidation {
  const ConfigValidation({
    this.targetError,
    this.portsError,
    this.urlError,
    this.advancedError,
  });

  final String? targetError;
  final String? portsError;
  final String? urlError;
  final String? advancedError;

  bool get isValid =>
      targetError == null &&
      portsError == null &&
      urlError == null &&
      advancedError == null;

  String? get firstError =>
      targetError ?? portsError ?? urlError ?? advancedError;
}

class ConfigValidator {
  const ConfigValidator._();

  static ConfigValidation validate(ScanConfig config) {
    String? targetError;
    String? portsError;
    String? urlError;
    String? advancedError;

    final target = config.target.trim();
    final isUrl = config.mode == ScanMode.url;

    if (target.isEmpty) {
      if (!isUrl || !config.hasUrlTemplate) {
        targetError = isUrl ? '请输入目标域名/IP，或填写完整的 URL 模板' : '请输入目标域名或 IP';
      }
    } else if (RegExp(r'\s').hasMatch(target)) {
      targetError = '目标不能包含空格';
    } else if (target.length > 2048) {
      targetError = '目标过长（最多 2048 字符）';
    }

    final portsText = config.portsExpression.trim();
    final needsPorts = !isUrl || _templateNeedsPorts(config);

    if (portsText.isEmpty) {
      if (needsPorts) {
        portsError = '端口不能为空，例如：22,80,443';
      }
    } else {
      try {
        PortParser.parse(portsText);
      } on PortParseException catch (error) {
        portsError = error.message;
      }
    }

    if (isUrl) {
      try {
        UrlExpander.expand(config);
      } on FormatException catch (error) {
        urlError = error.message;
      } on PortParseException catch (error) {
        urlError = error.message;
      }
    }

    if (config.concurrency < 1 || config.concurrency > 5000) {
      advancedError = '并发数需在 1-5000 之间';
    } else if (config.timeoutMs < 100 || config.timeoutMs > 60000) {
      advancedError = '超时需在 100-60000 毫秒之间';
    } else if (config.retries < 0 || config.retries > 5) {
      advancedError = '重试次数需在 0-5 之间';
    }

    if (!config.isSupportedHere) {
      targetError ??= '当前平台（Web）受浏览器限制，仅支持 URL 探测';
    }

    return ConfigValidation(
      targetError: targetError,
      portsError: portsError,
      urlError: urlError,
      advancedError: advancedError,
    );
  }

  static bool _templateNeedsPorts(ScanConfig config) {
    try {
      return UrlExpander.effectiveTemplate(config).contains('{port}');
    } catch (_) {
      return true;
    }
  }
}
