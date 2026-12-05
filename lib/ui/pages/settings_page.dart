import 'package:material_ui/material_ui.dart';

import '../../core/app_meta.dart';
import '../../core/models/scan_preset.dart';
import '../../core/platform_profile.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../widgets/common.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final settings = state.settings;
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: CustomScrollView(
          slivers: <Widget>[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              sliver: SliverList.list(
                children: <Widget>[
                  SectionCard(
                    title: '外观',
                    subtitle: '主题会立即生效',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SegmentedButton<String>(
                          showSelectedIcon: false,
                          segments: const <ButtonSegment<String>>[
                            ButtonSegment(
                              value: 'system',
                              label: Text('跟随系统'),
                              icon: Icon(
                                Icons.brightness_auto_rounded,
                                size: 18,
                              ),
                            ),
                            ButtonSegment(
                              value: 'light',
                              label: Text('浅色'),
                              icon: Icon(Icons.light_mode_rounded, size: 18),
                            ),
                            ButtonSegment(
                              value: 'dark',
                              label: Text('深色'),
                              icon: Icon(Icons.dark_mode_rounded, size: 18),
                            ),
                          ],
                          selected: <String>{settings.themeMode},
                          onSelectionChanged: (selection) {
                            state.updateSettings(
                              settings.copyWith(themeMode: selection.first),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: '扫描默认值',
                    subtitle: '用于新建扫描；已有配置不会被覆盖',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        InputDecorator(
                          decoration: const InputDecoration(
                            labelText: '默认连接预设',
                            prefixIcon: Icon(Icons.speed_rounded, size: 20),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<ScanPreset>(
                              isDense: true,
                              isExpanded: true,
                              value: settings.defaultPreset,
                              items: ScanPreset.values
                                  .map(
                                    (preset) => DropdownMenuItem<ScanPreset>(
                                      value: preset,
                                      child: Text(
                                        '${preset.label} · ${preset.description}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (preset) {
                                if (preset == null) return;
                                state.updateSettings(
                                  settings.copyWith(defaultPreset: preset),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('记住上次扫描配置'),
                          subtitle: const Text('下次启动时自动恢复目标、端口与参数'),
                          value: settings.rememberLastConfig,
                          onChanged: (value) => state.updateSettings(
                            settings.copyWith(rememberLastConfig: value),
                          ),
                        ),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('默认隐藏关闭端口'),
                          subtitle: const Text('结果列表只突出开放、可能开放与错误项'),
                          value: settings.hideClosedByDefault,
                          onChanged: (value) => state.updateSettings(
                            settings.copyWith(hideClosedByDefault: value),
                          ),
                        ),
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          onPressed: () => _reset(context, state),
                          icon: const Icon(Icons.restart_alt_rounded, size: 18),
                          label: const Text('恢复默认设置'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: '数据与隐私',
                    subtitle: '所有数据只保存在本机',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                '历史记录 ${state.history.length} 条（最多 50 条）',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: state.history.isEmpty
                                  ? null
                                  : () => _clearHistory(context, state),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                              ),
                              label: const Text('清空历史'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '本应用不包含遥测、账号或云同步。扫描结果、历史与设置仅存储在当前设备。',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: '关于',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.radar_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '$kAppName $kAppVersion',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '$kAppTagline · ${PlatformProfile.platformLabel}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SelectableText(
                          kRepoUrl,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '以 $kLicenseName 许可证开源。欢迎提交 Issue 与 Pull Request。',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            OutlinedButton.icon(
                              onPressed: () => showLicensePage(
                                context: context,
                                applicationName: kAppName,
                                applicationVersion: kAppVersion,
                                applicationLegalese:
                                    '© 2026 $kAppName contributors · $kLicenseName',
                              ),
                              icon: const Icon(
                                Icons.description_outlined,
                                size: 18,
                              ),
                              label: const Text('开源许可'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _showDisclaimer(context),
                              icon: const Icon(
                                Icons.gpp_maybe_outlined,
                                size: 18,
                              ),
                              label: const Text('免责声明'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _reset(BuildContext context, AppState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('恢复默认设置？'),
        content: const Text('主题、默认预设与显示偏好将恢复初始值，扫描历史会保留。'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('恢复'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.resetSettings();
      if (context.mounted) showAppSnack(context, '已恢复默认设置');
    }
  }

  Future<void> _clearHistory(BuildContext context, AppState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清空全部历史？'),
        content: const Text('该操作无法撤销，已导出的文件不受影响。'),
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

  void _showDisclaimer(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('合规与免责声明'),
        content: const SingleChildScrollView(
          child: Text(
            '本软件仅用于合法的网络运维、教学与已获授权的安全测试。\n\n'
            '使用者必须确保对扫描目标拥有明确授权，并遵守所在国家/地区的法律法规。'
            '未经授权扫描他人网络或主机可能构成违法行为。\n\n'
            '软件按“原样”提供，不附带任何明示或暗示担保；作者与贡献者不对使用本软件'
            '造成的任何直接或间接损失承担责任。',
            style: TextStyle(height: 1.55),
          ),
        ),
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('我知道了'),
          ),
        ],
      ),
    );
  }
}
