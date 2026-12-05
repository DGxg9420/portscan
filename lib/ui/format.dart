String _two(int value) => value.toString().padLeft(2, '0');

String formatDateTime(DateTime value) {
  final local = value.toLocal();
  return '${local.year}-${_two(local.month)}-${_two(local.day)} '
      '${_two(local.hour)}:${_two(local.minute)}';
}

String formatTime(DateTime value) {
  final local = value.toLocal();
  return '${_two(local.hour)}:${_two(local.minute)}:${_two(local.second)}';
}

String formatDuration(Duration duration) {
  if (duration.inSeconds < 1) return '${duration.inMilliseconds}ms';
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds % 60;
  if (minutes > 0) return '$minutes分${_two(seconds)}秒';
  final tenths = (duration.inMilliseconds % 1000) ~/ 100;
  return '${duration.inSeconds}.${tenths}s';
}

String formatEta(Duration? eta) {
  if (eta == null) return '计算中';
  if (eta.inSeconds < 1) return '<1s';
  if (eta.inMinutes < 1) return '${eta.inSeconds}s';
  return '${eta.inMinutes}m ${eta.inSeconds % 60}s';
}

String formatRate(double rate) {
  if (rate <= 0) return '0/s';
  if (rate >= 1000) return '${(rate / 1000).toStringAsFixed(1)}k/s';
  return '${rate.toStringAsFixed(0)}/s';
}

String formatPercent(double fraction) =>
    '${(fraction * 100).clamp(0, 100).toStringAsFixed(1)}%';
