import 'dart:async';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../models/scan_config.dart';
import '../models/scan_event.dart';
import '../models/scan_mode.dart';
import '../models/scan_progress.dart';
import '../models/scan_result.dart';
import '../models/scan_summary.dart';
import '../scan_task.dart';
import 'scan_runner_base.dart';

export 'scan_runner_base.dart';

ScanRunner createScanRunner() => WebScanRunner();

/// Browser implementation.
///
/// Browsers can only issue HTTP(S) requests, so the UI restricts this backend
/// to URL probing. Cross-origin targets must opt in with CORS; that limitation
/// is surfaced as a normal probe error.
class WebScanRunner implements ScanRunner {
  StreamController<ScanEvent>? _controller;
  http.Client? _client;
  bool _cancelled = false;

  @override
  Stream<ScanEvent> scan(ScanConfig config) {
    cancel();
    final controller = StreamController<ScanEvent>();
    _controller = controller;
    _cancelled = false;

    if (config.mode != ScanMode.url) {
      scheduleMicrotask(() {
        if (controller.isClosed) return;
        controller.add(const ScanFailedEvent('浏览器安全限制：Web 端仅支持 URL 探测模式'));
        controller.close();
      });
      return controller.stream;
    }

    _run(config, controller).whenComplete(() {
      if (!controller.isClosed) controller.close();
    });
    return controller.stream;
  }

  Future<void> _run(
    ScanConfig config,
    StreamController<ScanEvent> controller,
  ) async {
    final startedAt = DateTime.now();

    List<ScanTask> tasks;
    try {
      tasks = ScanPlanner.build(config);
    } on Object catch (error) {
      controller.add(ScanFailedEvent('URL 配置错误：$error'));
      return;
    }

    if (tasks.isEmpty) {
      controller.add(const ScanFailedEvent('没有可扫描的 URL，请检查配置'));
      return;
    }

    final total = tasks.length;
    controller.add(ScanStartedEvent(total: total));

    final client = http.Client();
    _client = client;
    final stopwatch = Stopwatch()..start();
    var nextIndex = 0;
    var completed = 0;
    var open = 0;
    var openFiltered = 0;
    var closed = 0;
    var errors = 0;
    var lastEmitMs = 0;

    ScanProgress progress({required bool finished}) => ScanProgress(
      total: total,
      completed: completed,
      open: open,
      openFiltered: openFiltered,
      closed: closed,
      error: errors,
      elapsed: stopwatch.elapsed,
      finished: finished,
    );

    void emit({bool force = false}) {
      if (controller.isClosed) return;
      final ms = stopwatch.elapsedMilliseconds;
      if (!force && ms - lastEmitMs < 120) return;
      lastEmitMs = ms;
      controller.add(ScanProgressEvent(progress(finished: false)));
    }

    Future<void> worker() async {
      while (!_cancelled && nextIndex < total) {
        final task = tasks[nextIndex++];
        final result = await _probe(client, task, config);
        if (controller.isClosed) return;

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
        controller.add(ScanResultEvent(result));
        emit(force: completed == total);
      }
    }

    final workerCount = min(min(config.concurrency, total), 24);
    try {
      await Future.wait<void>(
        List<Future<void>>.generate(workerCount, (_) => worker()),
      );
    } finally {
      client.close();
      _client = null;
    }

    if (_cancelled || controller.isClosed) return;

    emit(force: true);
    controller.add(
      ScanFinishedEvent(
        ScanSummary(
          config: config,
          startedAt: startedAt,
          finishedAt: DateTime.now(),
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

  Future<ScanResult> _probe(
    http.Client client,
    ScanTask task,
    ScanConfig config,
  ) async {
    final uri = task.url!;
    final stopwatch = Stopwatch()..start();
    final timeout = Duration(milliseconds: config.timeoutMs);

    try {
      final request = http.Request(config.httpMethod.toUpperCase(), uri)
        ..followRedirects = config.followRedirects
        ..headers['User-Agent'] = 'PortScan/1.0 (Flutter Web)';

      final response = await client.send(request).timeout(timeout);
      // Only headers matter; cancel the body stream immediately.
      unawaited(response.stream.listen(null).cancel());

      return ScanResult(
        target: uri.host,
        port: uri.port,
        protocol: uri.scheme.toUpperCase(),
        status: PortStatus.open,
        httpStatus: response.statusCode,
        durationMs: stopwatch.elapsedMilliseconds,
        timestamp: DateTime.now(),
        message:
            'HTTP ${response.statusCode}${response.reasonPhrase == null ? '' : ' ${response.reasonPhrase}'}',
        url: uri.toString(),
      );
    } catch (error) {
      return _classify(error, task, stopwatch);
    }
  }

  ScanResult _classify(Object error, ScanTask task, Stopwatch stopwatch) {
    final text = error.toString().toLowerCase();
    PortStatus status;
    String message;

    if (error is TimeoutException) {
      status = PortStatus.openFiltered;
      message = '超时（无响应或可能被过滤）';
    } else if (text.contains('cors') ||
        text.contains('failed to fetch') ||
        text.contains('xmlhttprequest error')) {
      status = PortStatus.error;
      message = '浏览器跨域限制（目标未允许 CORS）';
    } else if (text.contains('certificate') || text.contains('tls')) {
      status = PortStatus.error;
      message = 'TLS / 证书错误';
    } else {
      status = PortStatus.error;
      message = '请求失败：$error';
    }

    return ScanResult(
      target: task.url?.host ?? '',
      port: task.port,
      protocol: task.protocol,
      status: status,
      durationMs: stopwatch.elapsedMilliseconds,
      timestamp: DateTime.now(),
      message: message,
      url: task.url?.toString(),
    );
  }

  @override
  void cancel() {
    _cancelled = true;
    _client?.close();
    _client = null;
    final controller = _controller;
    if (controller != null && !controller.isClosed) {
      controller.add(const ScanCancelledEvent());
      controller.close();
    }
    _controller = null;
  }

  @override
  void dispose() => cancel();
}
