import 'package:material_ui/material_ui.dart';

import '../core/app_meta.dart';
import '../state/app_scope.dart';
import 'pages/help_page.dart';
import 'pages/history_page.dart';
import 'pages/scan_page.dart';
import 'pages/settings_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  bool _disclaimerChecked = false;

  static const List<NavigationDestination> _destinations =
      <NavigationDestination>[
        NavigationDestination(
          icon: Icon(Icons.radar_rounded),
          selectedIcon: Icon(Icons.radar_rounded),
          label: '扫描',
        ),
        NavigationDestination(
          icon: Icon(Icons.history_rounded),
          selectedIcon: Icon(Icons.history_rounded),
          label: '历史',
        ),
        NavigationDestination(
          icon: Icon(Icons.tune_rounded),
          selectedIcon: Icon(Icons.tune_rounded),
          label: '设置',
        ),
        NavigationDestination(
          icon: Icon(Icons.help_outline_rounded),
          selectedIcon: Icon(Icons.help_rounded),
          label: '帮助',
        ),
      ];

  void _go(int index) {
    if (!mounted) return;
    setState(() => _index = index);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_disclaimerChecked) return;
    _disclaimerChecked = true;
    final state = AppScope.of(context);
    if (!state.settings.disclaimerAccepted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showDisclaimer();
      });
    }
  }

  Future<void> _showDisclaimer() async {
    final state = AppScope.of(context);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          icon: Icon(Icons.gpp_maybe_rounded, color: theme.colorScheme.primary),
          title: const Text('使用前请确认'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  '$kAppName 是一个网络探测工具，仅用于学习、运维与安全测试。',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                const _Bullet(text: '只扫描你本人拥有或已获得书面授权的目标。'),
                const _Bullet(text: '未经授权的端口扫描在许多国家和地区可能违法。'),
                const _Bullet(text: '扫描公网目标时请遵守目标站点的服务条款与当地法律。'),
                const _Bullet(text: '工具作者不对任何滥用行为承担责任。'),
                const SizedBox(height: 12),
                Text(
                  '继续即表示你已知晓并同意上述约定。',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () {
                state.acceptDisclaimer();
                Navigator.of(dialogContext).pop();
              },
              child: const Text('我已知晓'),
            ),
          ],
        );
      },
    );
  }

  void _showAbout() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          title: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.radar_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              const Text(kAppName),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('版本 $kAppVersion · $kAppTagline'),
              const SizedBox(height: 8),
              SelectableText(
                kRepoUrl,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '基于 Flutter 构建，源代码以 $kLicenseName 许可证开源。'
                '仅用于授权的安全测试与网络运维。',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                showLicensePage(
                  context: context,
                  applicationName: kAppName,
                  applicationVersion: kAppVersion,
                );
              },
              child: const Text('开源许可'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('关闭'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 900;
    final extendedRail = width >= 1180;

    final pages = <Widget>[
      ScanPage(onNavigate: _go),
      HistoryPage(onNavigate: _go),
      const SettingsPage(),
      HelpPage(onNavigate: _go),
    ];

    final body = IndexedStack(index: _index, children: pages);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withValues(alpha: 0.65),
                  ],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.radar_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              kAppName,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            if (width >= 620) ...<Widget>[
              const SizedBox(width: 10),
              Text(
                kAppTagline,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (state.isRunning) ...<Widget>[
              const SizedBox(width: 12),
              const _RunningBadge(),
            ],
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: '关于 $kAppName',
            onPressed: _showAbout,
            icon: const Icon(Icons.info_outline_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: useRail
          ? Row(
              children: <Widget>[
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _go,
                  extended: extendedRail,
                  labelType: extendedRail
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  minExtendedWidth: 180,
                  leading: const SizedBox(height: 8),
                  destinations: _destinations
                      .map(
                        (destination) => NavigationRailDestination(
                          icon: destination.icon,
                          selectedIcon: destination.selectedIcon,
                          label: Text(destination.label),
                        ),
                      )
                      .toList(),
                ),
                VerticalDivider(
                  width: 1,
                  color: theme.colorScheme.outlineVariant,
                ),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: useRail
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _go,
              destinations: _destinations,
            ),
      floatingActionButton: state.isRunning
          ? FloatingActionButton.extended(
              onPressed: state.cancelScan,
              backgroundColor: theme.colorScheme.errorContainer,
              foregroundColor: theme.colorScheme.onErrorContainer,
              icon: const Icon(Icons.stop_rounded),
              label: const Text('取消扫描'),
            )
          : null,
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('•  '),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _RunningBadge extends StatelessWidget {
  const _RunningBadge();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            width: 10,
            height: 10,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '扫描中',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
