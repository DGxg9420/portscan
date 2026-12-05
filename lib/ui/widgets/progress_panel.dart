import 'package:material_ui/material_ui.dart';

import '../../core/models/scan_progress.dart';
import '../../core/models/scan_summary.dart';
import '../../state/app_state.dart';
import '../format.dart';
import '../theme.dart';
import 'common.dart';

class _StateChip extends StatelessWidget {
  const _StateChip({required this.status});

  final ScanRunStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      ScanRunStatus.running => AppTheme.running,
      ScanRunStatus.finished => AppTheme.open,
      ScanRunStatus.cancelled => AppTheme.closed,
      ScanRunStatus.failed => AppTheme.error,
      ScanRunStatus.idle => AppTheme.closed,
    };
    final label = switch (status) {
      ScanRunStatus.running => '进行中',
      ScanRunStatus.finished => '已完成',
      ScanRunStatus.cancelled => '已取消',
      ScanRunStatus.failed => '未完成',
      ScanRunStatus.idle => '空闲',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class ProgressPanel extends StatelessWidget {
  const ProgressPanel({
    super.key,
    required this.progress,
    required this.status,
    required this.summary,
  });

  final ScanProgress? progress;
  final ScanRunStatus status;
  final ScanSummary? summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = progress;
    if (current == null) return const SizedBox.shrink();

    final isRunning = status == ScanRunStatus.running;
    final fraction = isRunning ? current.fraction : 1.0;
    final completed = current.completed;
    final total = current.total;
    final elapsed = summary?.duration ?? current.elapsed;

    return SectionCard(
      title: isRunning ? '扫描进行中' : _finishedTitle(status),
      subtitle: isRunning
          ? '$completed / $total（${formatPercent(fraction)}）'
          : '共 $total 个任务 · 耗时 ${formatDuration(elapsed)}',
      trailing: _StateChip(status: status),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              backgroundColor: theme.colorScheme.primary.withValues(
                alpha: 0.12,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (isRunning)
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: <Widget>[
                _Metric(
                  icon: Icons.speed_rounded,
                  label: '速率',
                  value: formatRate(current.rate),
                ),
                _Metric(
                  icon: Icons.timer_outlined,
                  label: '已耗时',
                  value: formatDuration(elapsed),
                ),
                _Metric(
                  icon: Icons.hourglass_bottom_rounded,
                  label: '预计剩余',
                  value: formatEta(current.eta),
                ),
              ],
            ),
          if (isRunning) const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _CountChip(
                label: '开放',
                count: current.open,
                color: AppTheme.open,
              ),
              _CountChip(
                label: '可能开放',
                count: current.openFiltered,
                color: AppTheme.openFiltered,
              ),
              _CountChip(
                label: '关闭',
                count: current.closed,
                color: AppTheme.closed,
              ),
              _CountChip(
                label: '错误',
                count: current.error,
                color: AppTheme.error,
              ),
            ],
          ),
          if (status == ScanRunStatus.cancelled) ...<Widget>[
            const SizedBox(height: 12),
            const InfoBanner(
              icon: Icons.stop_circle_outlined,
              text: '扫描已取消，以上为已完成部分的结果。',
            ),
          ],
          if (isRunning &&
              completed > 20 &&
              current.openFiltered > completed * 0.5) ...<Widget>[
            const SizedBox(height: 12),
            const InfoBanner(
              icon: Icons.speed_rounded,
              color: AppTheme.openFiltered,
              text: '超时端口较多，疑似触发限速。建议降低并发、增大超时，或改用 URL 探测模式。',
            ),
          ],
        ],
      ),
    );
  }

  String _finishedTitle(ScanRunStatus status) => switch (status) {
    ScanRunStatus.cancelled => '扫描已取消',
    ScanRunStatus.failed => '扫描未完成',
    _ => '扫描完成',
  };
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 15, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          '$label ',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text.rich(
        TextSpan(
          children: <InlineSpan>[
            TextSpan(
              text: '$count ',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            TextSpan(
              text: label,
              style: TextStyle(
                color: color.withValues(alpha: 0.85),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
