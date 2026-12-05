import 'dart:async';
import 'dart:io';

import '../models/scan_result.dart';

class ErrorClassification {
  const ErrorClassification(this.status, this.message);

  final PortStatus status;
  final String message;
}

/// Turns low level network exceptions into the three-state model plus a
/// human readable (Chinese) explanation.
ErrorClassification classifyNetworkError(Object? error) {
  if (error == null) {
    return const ErrorClassification(PortStatus.openFiltered, '无响应（可能开放或被过滤）');
  }

  if (error is TimeoutException ||
      error is SocketException && _isTimeout(error)) {
    return const ErrorClassification(
      PortStatus.openFiltered,
      '超时（无响应或可能被防火墙过滤）',
    );
  }

  if (error is HandshakeException) {
    final text = '${error.message} ${error.toString()}'
        .toLowerCase()
        .replaceAll('_', ' ');
    if (text.contains('wrong version number') ||
        text.contains('unknown protocol') ||
        text.contains('http request')) {
      return const ErrorClassification(
        PortStatus.error,
        '协议不匹配（HTTP / HTTPS 用错）',
      );
    }
    if (text.contains('certificate') ||
        text.contains('cert') ||
        text.contains('x509')) {
      return const ErrorClassification(
        PortStatus.error,
        'TLS / 证书错误（可尝试跳过 TLS 校验）',
      );
    }
    return const ErrorClassification(PortStatus.error, 'TLS 握手失败');
  }

  if (error is SocketException) {
    final code = error.osError?.errorCode;
    final text = error.toString().toLowerCase();

    if (text.contains('refused') ||
        code == 111 || // Linux
        code == 61 || // macOS / iOS
        code == 10061) {
      return const ErrorClassification(PortStatus.closed, '连接被拒绝（端口未监听）');
    }

    if (text.contains('failed host lookup') ||
        text.contains('nodename nor servname') ||
        text.contains('name or service not known') ||
        text.contains('no address associated')) {
      return const ErrorClassification(PortStatus.error, '域名解析失败');
    }

    if (text.contains('no route') ||
        text.contains('unreachable') ||
        text.contains('network is down') ||
        text.contains('connection reset') ||
        text.contains('connection aborted')) {
      return const ErrorClassification(
        PortStatus.openFiltered,
        '网络不可达或连接被重置（可能被过滤）',
      );
    }

    return ErrorClassification(
      PortStatus.error,
      '网络错误${error.osError?.message.isNotEmpty == true ? '：${error.osError!.message}' : ''}',
    );
  }

  if (error is HttpException) {
    final text = error.message.toLowerCase();
    if (text.contains('connection closed') ||
        text.contains('connection reset')) {
      return const ErrorClassification(
        PortStatus.openFiltered,
        '连接被提前关闭（可能被过滤）',
      );
    }
    return const ErrorClassification(PortStatus.error, 'HTTP 协议错误');
  }

  if (error is FormatException) {
    return ErrorClassification(PortStatus.error, '格式错误：${error.message}');
  }

  final text = error.toString().toLowerCase();
  if (text.contains('refused')) {
    return const ErrorClassification(PortStatus.closed, '连接被拒绝（端口未监听）');
  }
  if (text.contains('timeout') || text.contains('timed out')) {
    return const ErrorClassification(PortStatus.openFiltered, '超时（无响应或可能被过滤）');
  }
  if (text.contains('certificate') || text.contains('tls')) {
    return const ErrorClassification(PortStatus.error, 'TLS / 证书错误');
  }
  if (text.contains('host lookup') || text.contains('dns')) {
    return const ErrorClassification(PortStatus.error, '域名解析失败');
  }
  return ErrorClassification(PortStatus.error, '探测失败：${_short(error)}');
}

bool _isTimeout(SocketException error) {
  final text = error.toString().toLowerCase();
  return text.contains('timed out') || text.contains('timeout');
}

String _short(Object error) {
  final text = error.toString().replaceAll('\n', ' ');
  return text.length <= 120 ? text : '${text.substring(0, 120)}…';
}
