import 'dart:collection';

/// Thrown when a port expression cannot be parsed.
class PortParseException implements Exception {
  const PortParseException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Parses expressions such as `22,80,443`, `1-1024` or
/// `8000-8100,8080,443` into a sorted, de-duplicated port list.
class PortParser {
  const PortParser._();

  static const int minPort = 1;
  static const int maxPort = 65535;

  /// Parses [input] and returns every port in ascending order.
  ///
  /// Throws [PortParseException] with a human readable (Chinese) message when
  /// the input is empty or malformed.
  static List<int> parse(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      throw const PortParseException('端口不能为空，例如：22,80,443 或 1-1024');
    }

    // Accept ASCII / full-width commas and any whitespace as separators so
    // pasted lists keep working.
    final normalized = trimmed
        .replaceAll('，', ',')
        .replaceAll('、', ',')
        .replaceAll(RegExp(r'\s+'), '');

    final result = SplayTreeSet<int>();

    for (final rawPart in normalized.split(',')) {
      if (rawPart.isEmpty) continue;

      final dash = rawPart.indexOf('-');
      if (dash < 0) {
        final value = _parseNumber(rawPart);
        _checkRange(value, value, rawPart);
        result.add(value);
        continue;
      }

      if (dash != rawPart.lastIndexOf('-')) {
        throw PortParseException('端口范围格式错误：“$rawPart”');
      }

      final loText = rawPart.substring(0, dash);
      final hiText = rawPart.substring(dash + 1);
      final lo = _parseNumber(loText);
      final hi = _parseNumber(hiText);
      _checkRange(lo, hi, rawPart);

      for (var port = lo; port <= hi; port++) {
        result.add(port);
      }
    }

    if (result.isEmpty) {
      throw const PortParseException('没有解析到有效端口');
    }

    return result.toList(growable: false);
  }

  /// Like [parse] but returns `null` instead of throwing.
  static List<int>? tryParse(String input) {
    try {
      return parse(input);
    } on PortParseException {
      return null;
    }
  }

  static int _parseNumber(String text) {
    if (text.isEmpty) {
      throw PortParseException('缺少端口数字：$text');
    }
    final value = int.tryParse(text);
    if (value == null) {
      throw PortParseException('“$text” 不是有效数字');
    }
    return value;
  }

  static void _checkRange(int lo, int hi, String raw) {
    if (lo < minPort || lo > maxPort || hi < minPort || hi > maxPort) {
      throw PortParseException('端口必须在 $minPort-$maxPort 之间：“$raw”');
    }
    if (lo > hi) {
      throw PortParseException('端口范围起始值不能大于结束值：“$raw”');
    }
  }
}
