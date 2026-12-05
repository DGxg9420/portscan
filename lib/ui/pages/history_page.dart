import 'package:material_ui/material_ui.dart';

import '../../core/models/history_entry.dart';
import '../../core/models/scan_mode.dart';
import '../../core/models/scan_result.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);

    if (state.history.isEmpty) {
      return EmptyState(
        icon: Icons.history_toggle_off_rounded,
        title: '还没有扫描历史',
        message: '每次扫描完成后都会自动记录在这里，最多保留 50 条。',
        action: FilledButton.icon(
          onPressed: () => onNavigate(0),
          icon: const Icon(Icons.radar_rounded),
          label: const Text('去扫描'),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: CustomScrollView(
          slivers: <Widget>[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: <Widget>[
                    Text(
                      '扫描历史',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${state.history.length} 条',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _confirmClear(context, state),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('清空'),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              sliver: SliverList.separated(
                itemCount: state.history.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final entry = state.history[index];
                  return _HistoryCard(
                    entry: entry,
                    onRescan: () {
                      if (state.isRunning) {
                        showAppSnack(context, '请先取消当前扫描', isError: true);
                        return;
                      }
                      state.loadConfig(entry.config);
                      onNavigate(0);
                    },
                    onDelete: () => state.deleteHistory(entry.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, AppState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清空全部历史？'),
        content: const Text('该操作不会删除已经导出的文件，但历史记录无法恢复。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.clearHistory();
      if (context.mounted) showAppSnack(context, '历史记录已清空');
    }
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.entry,
    required this.onRescan,
    required this.onDelete,
  });

  final HistoryEntry entry;
  final VoidCallback onRescan;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = entry.summary;
    final config = summary.config;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    config.mode.name == 'url'
                        ? Icons.link_rounded
                        : Icons.lan_outlined,
                    size: 19,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        config.displayTarget,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${config.mode.label} · ${formatDateTime(summary.startedAt)}'
                        ' · 耗时 ${formatDuration(summary.duration)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (summary.cancelled)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.openFiltered.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      '已取消',
                      style: TextStyle(
                        color: AppTheme.openFiltered,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: <Widget>[
                _MiniCount(
                  label: '开放',
                  count: summary.open,
                  color: AppTheme.open,
                ),
                _MiniCount(
                  label: '可能开放',
                  count: summary.openFiltered,
                  color: AppTheme.openFiltered,
                ),
                _MiniCount(
                  label: '关闭',
                  count: summary.closed,
                  color: AppTheme.closed,
                ),
                _MiniCount(
                  label: '错误',
                  count: summary.error,
                  color: AppTheme.error,
                ),
                Text(
                  '共 ${summary.total}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '端口: ${config.portsExpression.isEmpty ? '—' : config.portsExpression}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('删除'),
                ),
                FilledButton.tonalIcon(
                  onPressed: onRescan,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('复扫'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniCount extends StatelessWidget {
  const _MiniCount({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        StatusDot(
          status: label == '开放'
              ? PortStatus.open
              : label == '可能开放'
              ? PortStatus.openFiltered
              : label == '关闭'
              ? PortStatus.closed
              : PortStatus.error,
          size: 8,
        ),
        const SizedBox(width: 5),
        Text(
          '$label $count',
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
