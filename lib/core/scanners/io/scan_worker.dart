import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import '../../scan_task.dart';
import '../../models/scan_config.dart';
import '../../models/scan_event.dart';
import '../../models/scan_mode.dart';
import '../../models/scan_progress.dart';
import '../../models/scan_result.dart';
import '../../models/scan_summary.dart';
import '../../net/error_classifier.dart';
import 'tcp_scanner.dart';
import 'udp_scanner.dart';
import 'url_prober.dart';

/// Entry point executed inside the background isolate.
Future<void> scanIsolateEntry(List<Object?> args) async {
  final sendPort = args[0] as SendPort;
  final config = args[1] as ScanConfig;
  final startedAt = DateTime.now();

  try {
    await _runScan(config: config, send: sendPort, startedAt: startedAt);
  } catch (error) {
    sendPort.send(ScanFailedEvent(_describeFailure(error)));
  }
}

Future<void> _runScan({
  required ScanConfig config,
  required SendPort send,
  required DateTime startedAt,
}) async {
  final tasks = ScanPlanner.build(config);
  if (tasks.isEmpty) {
    send.send(const ScanFailedEvent('没有可扫描的任务，请检查端口或 URL 配置'));
    return;
  }

  final total = tasks.length;
  send.send(ScanStartedEvent(total: total));

  final stopwatch = Stopwatch()..start();
  final tcpScanner = TcpScanner();
  final udpScanner = UdpScanner();

  UrlProber? urlProber;
  if (config.mode == ScanMode.url) {
    urlProber = UrlProber(config);
  }

  InternetAddress? address;
  if (config.mode != ScanMode.url) {
    final host = _extractHost(config.target);
    try {
      address = await _resolve(host);
    } on Object catch (error) {
      send.send(
        ScanFailedEvent('域名解析失败：${_extractHost(config.target)}（$error）'),
      );
      urlProber?.close();
      return;
    }
  }

  var nextIndex = 0;
  var completed = 0;
  var open = 0;
  var openFiltered = 0;
  var closed = 0;
  var errors = 0;
  var lastEmitMs = 0;

  ScanProgress buildProgress({required bool finished}) {
    return ScanProgress(
      total: total,
      completed: completed,
      open: open,
      openFiltered: openFiltered,
      closed: closed,
      error: errors,
      elapsed: stopwatch.elapsed,
      finished: finished,
    );
  }

  void emitProgress({bool force = false}) {
    final ms = stopwatch.elapsedMilliseconds;
    if (!force && ms - lastEmitMs < 120) return;
    lastEmitMs = ms;
    send.send(ScanProgressEvent(buildProgress(finished: false)));
  }

  Future<ScanResult> execute(ScanTask task) async {
    switch (task.protocol) {
      case 'TCP':
        return tcpScanner.probe(
          address: address!,
          target: task.url?.host ?? _extractHost(config.target),
          port: task.port,
          timeoutMs: config.timeoutMs,
          retries: config.retries,
        );
      case 'UDP':
        return udpScanner.probe(
          address: address!,
          target: _extractHost(config.target),
          port: task.port,
          timeoutMs: config.timeoutMs,
        );
      default:
        var result = await urlProber!.probe(task.url!, config);
        // URL probes are the most accurate mode; retry transient timeouts
        // once so CDN edge hiccups do not become false negatives.
        if (result.status == PortStatus.openFiltered && config.retries > 0) {
          await Future<void>.delayed(const Duration(milliseconds: 350));
          result = await urlProber!.probe(task.url!, config);
        }
        return result;
    }
  }

  Future<void> worker() async {
    while (true) {
      if (nextIndex >= total) return;
      final task = tasks[nextIndex++];

      ScanResult result;
      try {
        result = await execute(task);
      } catch (error) {
        final classification = classifyNetworkError(error);
        result = ScanResult(
          target: task.url?.host ?? _extractHost(config.target),
          port: task.port,
          protocol: task.protocol,
          status: classification.status,
          durationMs: 0,
          timestamp: DateTime.now(),
          message: classification.message,
          url: task.url?.toString(),
        );
      }

      switch (result.status) {
        case PortStatus.open:
          open++;
        case PortStatus.openFiltered:
          openFiltered++;
        case PortStatus.closed:
          closed++;
        case PortStatus.error:
          errors++;
      }

      completed++;
      send.send(ScanResultEvent(result));
      emitProgress(force: completed == total);
    }
  }

  try {
    final workerCount = min(
      min(config.concurrency.clamp(1, 2000).toInt(), total),
      2000,
    );
    await Future.wait<void>(
      List<Future<void>>.generate(workerCount, (_) => worker()),
    );
  } finally {
    urlProber?.close();
  }

  final finishedAt = DateTime.now();
  final progress = buildProgress(finished: true);
  send.send(ScanProgressEvent(progress));
  send.send(
    ScanFinishedEvent(
      ScanSummary(
        config: config,
        startedAt: startedAt,
        finishedAt: finishedAt,
        total: total,
        open: open,
        openFiltered: openFiltered,
        closed: closed,
        error: errors,
        cancelled: false,
      ),
    ),
  );
}

Future<InternetAddress> _resolve(String host) async {
  final literal = InternetAddress.tryParse(host);
  if (literal != null) return literal;

  final addresses = await InternetAddress.lookup(host);
  if (addresses.isEmpty) {
    throw const SocketException('没有可用的 IP 地址');
  }
  return addresses.firstWhere(
    (item) => item.type == InternetAddressType.IPv4,
    orElse: () => addresses.first,
  );
}

String _extractHost(String target) {
  final trimmed = target.trim();
  if (trimmed.contains('://')) {
    return Uri.tryParse(trimmed)?.host ?? trimmed;
  }
  return Uri.tryParse('http://$trimmed')?.host ?? trimmed;
}

String _describeFailure(Object error) {
  if (error is FormatException) return error.message;
  if (error is SocketException) return '网络错误：${error.message}';
  return '扫描失败：$error';
}
