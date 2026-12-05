import 'models/scan_config.dart';
import 'models/scan_mode.dart';
import 'url_expander.dart';

/// One unit of network work.
class ScanTask {
  const ScanTask({required this.port, required this.protocol, this.url});

  final int port;

  /// `TCP`, `UDP`, `HTTP` or `HTTPS`.
  final String protocol;
  final Uri? url;

  bool get isSocketTask => protocol == 'TCP' || protocol == 'UDP';
}

class ScanPlanner {
  const ScanPlanner._();

  static List<ScanTask> build(ScanConfig config) {
    switch (config.mode) {
      case ScanMode.tcp:
        return config.parsedPorts
            .map((port) => ScanTask(port: port, protocol: 'TCP'))
            .toList(growable: false);
      case ScanMode.udp:
        return config.parsedPorts
            .map((port) => ScanTask(port: port, protocol: 'UDP'))
            .toList(growable: false);
      case ScanMode.both:
        return <ScanTask>[
          for (final port in config.parsedPorts) ...<ScanTask>[
            ScanTask(port: port, protocol: 'TCP'),
            ScanTask(port: port, protocol: 'UDP'),
          ],
        ];
      case ScanMode.url:
        return UrlExpander.expand(config)
            .map((uri) {
              return ScanTask(
                port: uri.port,
                protocol: uri.scheme.toUpperCase(),
                url: uri,
              );
            })
            .toList(growable: false);
    }
  }

  static int count(ScanConfig config) {
    try {
      return build(config).length;
    } catch (_) {
      return 0;
    }
  }
}
