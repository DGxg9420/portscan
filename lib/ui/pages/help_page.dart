import 'package:material_ui/material_ui.dart';

import '../../core/app_meta.dart';
import '../../core/examples.dart';
import '../../core/models/scan_mode.dart';
import '../../core/platform_profile.dart';
import '../../state/app_scope.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 980),
        child: CustomScrollView(
          slivers: <Widget>[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
              sliver: SliverList.list(
                children: <Widget>[
                  const InfoBanner(
                    icon: Icons.verified_user_outlined,
                    text:
                        '合规提示：只扫描你本人拥有或已获得明确授权的目标。'
                        '未经授权的端口扫描可能违反法律法规与服务条款。',
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: '快速开始',
                    subtitle: '四步完成一次扫描',
                    child: Column(
                      children: const <Widget>[
                        _Step(
                          index: 1,
                          title: '填写目标',
                          description: '输入域名或 IP；URL 模式可填写完整 URL 模板。',
                        ),
                        _Step(
                          index: 2,
                          title: '选择模式与端口',
                          description: '确认服务可用性优先用 URL 探测；内网摸底可用 TCP。',
                        ),
                        _Step(
                          index: 3,
                          title: '调整预设',
                          description: '内网/均衡/公网三种预设会自动设置并发与超时，高级参数可继续微调。',
                        ),
                        _Step(
                          index: 4,
                          title: '开始扫描并导出',
                          description: '结果实时出现，完成后可导出 JSON / CSV / TXT。',
                          last: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: '扫描模式怎么选',
                    child: Column(
                      children: <Widget>[
                        for (final mode in ScanMode.values)
                          _ModeRow(mode: mode),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: '内置示例',
                    subtitle: '域名统一使用 example.com 脱敏，可一键填入扫描页',
                    child: Column(
                      children: ExampleLibrary.examples.map((example) {
                        final mode = example.config.mode;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: theme.colorScheme.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: state.isRunning
                                  ? null
                                  : () {
                                      state.loadConfig(example.config);
                                      onNavigate(0);
                                      showAppSnack(
                                        context,
                                        '已填入示例：${example.title}',
                                      );
                                    },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Icon(
                                      mode == ScanMode.url
                                          ? Icons.link_rounded
                                          : Icons.lan_outlined,
                                      size: 19,
                                      color: theme.colorScheme.primary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            example.title,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            example.description,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: theme
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '填入',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: theme.colorScheme.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: '平台能力差异',
                    subtitle: '浏览器与移动系统存在系统级限制，应用会明确降级而不是静默失败',
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingTextStyle: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        dataTextStyle: theme.textTheme.labelSmall,
                        columns: const <DataColumn>[
                          DataColumn(label: Text('平台')),
                          DataColumn(label: Text('TCP')),
                          DataColumn(label: Text('UDP')),
                          DataColumn(label: Text('URL')),
                          DataColumn(label: Text('SYN')),
                        ],
                        rows: <DataRow>[
                          _PlatformRow('Windows', true, true, true, false),
                          _PlatformRow('macOS', true, true, true, false),
                          _PlatformRow('Linux', true, true, true, null),
                          _PlatformRow('Android', true, null, true, false),
                          _PlatformRow('iOS', null, null, true, false),
                          _PlatformRow('Web', false, false, true, false),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: '常见问题',
                    child: Column(
                      children: const <Widget>[
                        _Faq(
                          question: 'TCP 与 URL 模式有什么区别？',
                          answer:
                              'TCP 只验证握手是否成功，对 CDN/负载均衡域名可能连到边缘节点；'
                              'URL 模式发送真实 HTTP(S) 请求，更接近“业务是否可用”。'
                              '确认服务可用性时优先使用 URL 模式。',
                        ),
                        _Faq(
                          question: '为什么 UDP 结果显示“可能开放”？',
                          answer:
                              'UDP 无连接，目标不回复时无法区分“开放但无应答”和“被防火墙过滤”，'
                              '因此协议层只能给出 open|filtered 语义。',
                        ),
                        _Faq(
                          question: '公网 CDN 域名结果为什么不稳定？',
                          answer:
                              'CDN 会按地理与负载返回不同 IP，不同节点开放情况可能不同。'
                              '建议固定 IP 复测，或改用 URL 模式。',
                        ),
                        _Faq(
                          question: '并发越高越好吗？',
                          answer:
                              '不是。并发过高会耗尽本机临时端口、触发目标限速，表现为大面积超时。'
                              '公网建议使用“公网”预设或更低并发。',
                        ),
                        _Faq(
                          question: 'Web 端为什么只能 URL 探测？',
                          answer: '浏览器沙箱不允许直接建立原始 TCP/UDP 连接。跨域请求还需要目标允许 CORS。',
                        ),
                        _Faq(
                          question: '扫描数据会上传到服务器吗？',
                          answer: '不会。应用没有账号、遥测与云同步；结果、历史与设置只保存在本机。',
                        ),
                        _Faq(
                          question: '如何导出结果？',
                          answer:
                              '扫描完成后，在结果区右上角选择“导出”，支持 JSON、CSV 与 TXT。'
                              '桌面端默认写入“下载”目录，移动端写入应用文档目录并提示路径。',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: '关于与贡献',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '$kAppName $kAppVersion · $kAppTagline'
                          '（当前平台：${PlatformProfile.platformLabel}）',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          kRepoUrl,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '项目以 $kLicenseName 许可证开源。欢迎提交 Issue、'
                          '改进建议或 Pull Request；提交前请阅读 CONTRIBUTING.md。',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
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
}

class _Step extends StatelessWidget {
  const _Step({
    required this.index,
    required this.title,
    required this.description,
    this.last = false,
  });

  final int index;
  final String title;
  final String description;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$index',
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({required this.mode});

  final ScanMode mode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              mode == ScanMode.url
                  ? Icons.link_rounded
                  : mode == ScanMode.both
                  ? Icons.swap_horiz_rounded
                  : Icons.lan_outlined,
              size: 17,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      mode.label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (mode == ScanMode.url) ...<Widget>[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.open.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          '推荐',
                          style: TextStyle(
                            color: AppTheme.open,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  mode.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Faq extends StatelessWidget {
  const _Faq({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 10),
        title: Text(
          question,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        children: <Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              answer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlatformRow extends DataRow {
  _PlatformRow(String platform, bool? tcp, bool? udp, bool? url, bool? syn)
    : super(
        cells: <DataCell>[
          DataCell(Text(platform)),
          DataCell(_Capability(ok: tcp)),
          DataCell(_Capability(ok: udp)),
          DataCell(_Capability(ok: url)),
          DataCell(_Capability(ok: syn)),
        ],
      );
}

class _Capability extends StatelessWidget {
  const _Capability({required this.ok});

  /// true = supported, false = unsupported, null = limited.
  final bool? ok;

  @override
  Widget build(BuildContext context) {
    if (ok == true) {
      return const Icon(
        Icons.check_circle_rounded,
        size: 17,
        color: AppTheme.open,
      );
    }
    if (ok == false) {
      return const Icon(Icons.cancel_rounded, size: 17, color: AppTheme.closed);
    }
    return const Icon(
      Icons.warning_amber_rounded,
      size: 17,
      color: AppTheme.openFiltered,
    );
  }
}
