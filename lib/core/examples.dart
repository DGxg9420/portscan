import 'models/scan_config.dart';
import 'models/scan_mode.dart';
import 'models/scan_preset.dart';

class ExampleScan {
  const ExampleScan({
    required this.title,
    required this.description,
    required this.config,
  });

  final String title;
  final String description;
  final ScanConfig config;
}

class PortPresetEntry {
  const PortPresetEntry(this.label, this.value);

  final String label;
  final String value;
}

/// Built-in examples. Every host uses the reserved `example.com` domain so the
/// examples never point at third-party infrastructure.
class ExampleLibrary {
  const ExampleLibrary._();

  static const List<PortPresetEntry> portPresets = <PortPresetEntry>[
    PortPresetEntry(
      '常用端口',
      '21,22,23,25,53,80,110,143,443,445,3306,3389,5432,6379,8080,8443',
    ),
    PortPresetEntry('Web 端口', '80,443,8000-8100,8443,9000'),
    PortPresetEntry('1-1024', '1-1024'),
    PortPresetEntry('全端口', '1-65535'),
  ];

  static const List<ExampleScan> examples = <ExampleScan>[
    ExampleScan(
      title: 'TCP 常见端口扫描',
      description: '对 example.com 的 16 个常见端口做 TCP 全连接探测。',
      config: ScanConfig(
        target: 'example.com',
        mode: ScanMode.tcp,
        portsExpression:
            '21,22,23,25,53,80,110,143,443,445,3306,3389,5432,6379,8080,8443',
        concurrency: 200,
        timeoutMs: 2000,
      ),
    ),
    ExampleScan(
      title: 'TCP 1-1024',
      description: '扫描 1024 个知名端口，适合快速摸底。',
      config: ScanConfig(
        target: 'example.com',
        mode: ScanMode.tcp,
        portsExpression: '1-1024',
        concurrency: 500,
        timeoutMs: 1500,
      ),
    ),
    ExampleScan(
      title: 'TCP + UDP 全端口',
      description: '1-65535 的 TCP 与 UDP 全量扫描，耗时较长，请谨慎使用。',
      config: ScanConfig(
        target: 'example.com',
        mode: ScanMode.both,
        portsExpression: '1-65535',
        concurrency: 500,
        timeoutMs: 2000,
      ),
    ),
    ExampleScan(
      title: 'URL 单页探测',
      description: '对 https://example.com/ 发 HEAD 请求，只读取响应头。',
      config: ScanConfig(
        target: 'example.com',
        mode: ScanMode.url,
        portsExpression: '',
        urlTemplate: 'https://example.com/',
        concurrency: 8,
        timeoutMs: 5000,
      ),
    ),
    ExampleScan(
      title: '跳过 TLS 校验',
      description: '用于自签名证书场景。开启前会要求二次确认。',
      config: ScanConfig(
        target: 'example.com',
        mode: ScanMode.url,
        portsExpression: '',
        urlTemplate: 'https://example.com/',
        insecureTls: true,
        timeoutMs: 5000,
      ),
    ),
    ExampleScan(
      title: '{port} 变端口展开',
      description: '把模板中的 {port} 替换为每个端口，探测多个 HTTPS 服务。',
      config: ScanConfig(
        target: 'example.com',
        mode: ScanMode.url,
        portsExpression: '80,443,8080,8443',
        urlTemplate: 'https://example.com:{port}/',
        concurrency: 8,
        timeoutMs: 5000,
      ),
    ),
    ExampleScan(
      title: 'HEAD + 跟随重定向',
      description: '跟随 3xx 跳转，确认最终页面是否可访问。',
      config: ScanConfig(
        target: 'example.com',
        mode: ScanMode.url,
        portsExpression: '80,8080',
        urlTemplate: 'http://example.com:{port}/',
        followRedirects: true,
        timeoutMs: 5000,
      ),
    ),
    ExampleScan(
      title: '内网快速摸底',
      description: '把目标换成你已获授权的内网主机，500ms 超时。',
      config: ScanConfig(
        target: '192.168.1.1',
        mode: ScanMode.tcp,
        portsExpression: '22,80,443,445,3389,8080',
        concurrency: 200,
        timeoutMs: 500,
        preset: ScanPreset.intranet,
      ),
    ),
  ];
}
