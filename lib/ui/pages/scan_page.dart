import 'package:material_ui/material_ui.dart';

import '../../core/config_validator.dart';
import '../../core/examples.dart';
import '../../core/export/exporter.dart';
import '../../core/models/scan_config.dart';
import '../../core/models/scan_mode.dart';
import '../../core/models/scan_preset.dart';
import '../../core/models/scan_result.dart';
import '../../core/platform_profile.dart';
import '../../core/scan_task.dart';
import '../../state/app_scope.dart';
import '../../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/progress_panel.dart';
import '../widgets/result_tile.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final TextEditingController _searchController = TextEditingController();
  PortStatus? _statusFilter;
  bool _hideClosed = true;
  bool _hideInitialized = false;

  List<ScanResult> _filteredCache = const <ScanResult>[];
  int _cacheLength = -1;
  String _cacheQuery = '';
  PortStatus? _cacheStatusFilter;
  bool _cacheHideClosed = true;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() => setState(() {});

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hideInitialized) return;
    _hideInitialized = true;
    _hideClosed = AppScope.of(context).settings.hideClosedByDefault;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ScanResult> _filtered(List<ScanResult> all) {
    final query = _searchController.text.trim().toLowerCase();
    if (all.length == _cacheLength &&
        query == _cacheQuery &&
        _statusFilter == _cacheStatusFilter &&
        _hideClosed == _cacheHideClosed) {
      return _filteredCache;
    }

    final filtered = <ScanResult>[];
    for (final result in all) {
      if (_hideClosed && result.status == PortStatus.closed) continue;
      if (_statusFilter != null && result.status != _statusFilter) continue;
      if (query.isNotEmpty) {
        final haystack =
            '${result.target} ${result.port} ${result.protocol} '
                    '${result.status.code} ${result.status.label} '
                    '${result.url ?? ''} ${result.message ?? ''}'
                .toLowerCase();
        if (!haystack.contains(query)) continue;
      }
      filtered.add(result);
    }

    _filteredCache = filtered;
    _cacheLength = all.length;
    _cacheQuery = query;
    _cacheStatusFilter = _statusFilter;
    _cacheHideClosed = _hideClosed;
    return filtered;
  }

  Future<void> _export(AppState state, ExportFormat format) async {
    try {
      final location = await state.export(format);
      if (!mounted) return;
      if (location == null) {
        showAppSnack(context, '当前没有可导出的扫描结果');
      } else {
        showAppSnack(context, '已导出：$location');
      }
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, '导出失败：$error', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1080;

    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 432,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 24),
              child: _formArea(state),
            ),
          ),
          VerticalDivider(
            width: 1,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          Expanded(child: CustomScrollView(slivers: _resultSlivers(state, 24))),
        ],
      );
    }

    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          sliver: SliverToBoxAdapter(child: _formArea(state)),
        ),
        ..._resultSlivers(state, 16),
      ],
    );
  }

  Widget _formArea(AppState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _ScanForm(
          key: ValueKey<int>(state.configRevision),
          initialConfig: state.config,
          isRunning: state.isRunning,
          formError: state.formError,
          onChanged: state.updateConfig,
          onStart: () => state.startScan(),
          onCancel: state.cancelScan,
          onOpenExamples: () => widget.onNavigate(3),
        ),
        if (state.progress != null) ...<Widget>[
          const SizedBox(height: 14),
          ProgressPanel(
            progress: state.progress,
            status: state.status,
            summary: state.summary,
          ),
        ],
        if (_looksLikeCdn(state.config)) ...<Widget>[
          const SizedBox(height: 12),
          const InfoBanner(
            icon: Icons.cloud_outlined,
            color: AppTheme.openFiltered,
            text:
                '检测到目标可能是 CDN 域名：不同节点/解析结果会导致扫描结果漂移，'
                '建议固定 IP 复测，或优先使用 URL 探测模式确认服务可用性。',
          ),
        ],
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              Icons.verified_user_outlined,
              size: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 5),
            Text(
              '仅扫描你拥有或已获授权的目标',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _resultSlivers(AppState state, double horizontalPadding) {
    final filtered = _filtered(state.results);
    return <Widget>[
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          18,
          horizontalPadding,
          4,
        ),
        sliver: SliverToBoxAdapter(
          child: _ResultsHeader(
            results: state.results,
            filtered: filtered,
            searchController: _searchController,
            statusFilter: _statusFilter,
            hideClosed: _hideClosed,
            canExport: state.summary != null && state.results.isNotEmpty,
            onExport: (format) => _export(state, format),
            onClear: state.isRunning ? null : state.clearResults,
            onStatusFilter: (status) {
              setState(() {
                _statusFilter = status;
                if (status == PortStatus.closed) _hideClosed = false;
              });
            },
            onToggleHideClosed: (value) {
              setState(() {
                _hideClosed = value;
                if (value && _statusFilter == PortStatus.closed) {
                  _statusFilter = null;
                }
              });
            },
          ),
        ),
      ),
      if (filtered.isEmpty)
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            4,
            horizontalPadding,
            40,
          ),
          sliver: SliverToBoxAdapter(child: _emptyResults(state)),
        )
      else
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            8,
            horizontalPadding,
            0,
          ),
          sliver: SliverList.builder(
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              return ResultTile(result: filtered[index]);
            },
          ),
        ),
      SliverToBoxAdapter(child: SizedBox(height: state.isRunning ? 110 : 40)),
    ];
  }

  Widget _emptyResults(AppState state) {
    if (state.isRunning) {
      return const EmptyState(
        icon: Icons.radar_rounded,
        title: '扫描进行中',
        message: '结果会实时出现在这里。默认隐藏关闭端口，可随时取消扫描。',
      );
    }
    if (state.results.isNotEmpty) {
      return const EmptyState(
        icon: Icons.filter_alt_off_outlined,
        title: '没有匹配的结果',
        message: '试试清除搜索关键词或切换状态筛选。',
      );
    }
    return const EmptyState(
      icon: Icons.travel_explore_rounded,
      title: '还没有扫描结果',
      message: '在左侧配置目标与端口，点击“开始扫描”。首次使用可先看看内置示例。',
    );
  }

  bool _looksLikeCdn(ScanConfig config) {
    if (config.mode == ScanMode.url) return false;
    final target = config.target.toLowerCase();
    if (target.isEmpty) return false;
    const markers = <String>[
      'cloudflare',
      'akamai',
      'fastly',
      'cloudfront',
      'azureedge',
      'edgesuite',
      'edgekey',
      'bunnycdn',
      'gcdn',
      'cdn',
    ];
    return markers.any(target.contains);
  }
}

class _ResultsHeader extends StatelessWidget {
  const _ResultsHeader({
    required this.results,
    required this.filtered,
    required this.searchController,
    required this.statusFilter,
    required this.hideClosed,
    required this.canExport,
    required this.onExport,
    required this.onClear,
    required this.onStatusFilter,
    required this.onToggleHideClosed,
  });

  final List<ScanResult> results;
  final List<ScanResult> filtered;
  final TextEditingController searchController;
  final PortStatus? statusFilter;
  final bool hideClosed;
  final bool canExport;
  final ValueChanged<ExportFormat> onExport;
  final VoidCallback? onClear;
  final ValueChanged<PortStatus?> onStatusFilter;
  final ValueChanged<bool> onToggleHideClosed;

  int _count(PortStatus status) =>
      results.where((result) => result.status == status).length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final closedCount = _count(PortStatus.closed);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(
              Icons.view_list_rounded,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Text(
              '结果',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${filtered.length}/${results.length}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Spacer(),
            PopupMenuButton<ExportFormat>(
              enabled: canExport,
              tooltip: '导出结果',
              onSelected: onExport,
              itemBuilder: (context) => ExportFormat.values
                  .map(
                    (format) => PopupMenuItem<ExportFormat>(
                      value: format,
                      child: Row(
                        children: <Widget>[
                          const Icon(Icons.download_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text('导出 ${format.label}'),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.download_rounded,
                      size: 18,
                      color: canExport
                          ? theme.colorScheme.primary
                          : theme.disabledColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '导出',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: canExport
                            ? theme.colorScheme.primary
                            : theme.disabledColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: '清空结果',
              onPressed: results.isEmpty ? null : onClear,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: searchController,
                decoration: InputDecoration(
                  hintText: '搜索端口、状态、地址或说明',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '清除搜索',
                          onPressed: searchController.clear,
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: Text(hideClosed ? '已隐藏关闭' : '显示全部'),
              selected: hideClosed,
              onSelected: (value) => onToggleHideClosed(value),
              avatar: Icon(
                hideClosed
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: <Widget>[
            ChoiceChip(
              label: Text('全部 ${results.length}'),
              selected: statusFilter == null,
              onSelected: (_) => onStatusFilter(null),
            ),
            for (final status in const <PortStatus>[
              PortStatus.open,
              PortStatus.openFiltered,
              PortStatus.closed,
              PortStatus.error,
            ])
              ChoiceChip(
                avatar: Icon(
                  statusIcon(status),
                  size: 14,
                  color: statusColor(status),
                ),
                label: Text('${status.label} ${_count(status)}'),
                selected: statusFilter == status,
                onSelected: (_) => onStatusFilter(status),
              ),
          ],
        ),
        if (hideClosed && closedCount > 0) ...<Widget>[
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              Text(
                '已隐藏 $closedCount 个关闭端口',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              TextButton(
                onPressed: () => onToggleHideClosed(false),
                child: const Text('显示'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ScanForm extends StatefulWidget {
  const _ScanForm({
    super.key,
    required this.initialConfig,
    required this.isRunning,
    required this.formError,
    required this.onChanged,
    required this.onStart,
    required this.onCancel,
    required this.onOpenExamples,
  });

  final ScanConfig initialConfig;
  final bool isRunning;
  final String? formError;
  final ValueChanged<ScanConfig> onChanged;
  final VoidCallback onStart;
  final VoidCallback onCancel;
  final VoidCallback onOpenExamples;

  @override
  State<_ScanForm> createState() => _ScanFormState();
}

class _ScanFormState extends State<_ScanForm> {
  late ScanConfig _config;
  late final TextEditingController _targetController;
  late final TextEditingController _portsController;
  late final TextEditingController _urlController;
  late final TextEditingController _concurrencyController;
  late final TextEditingController _timeoutController;

  @override
  void initState() {
    super.initState();
    _config = widget.initialConfig;
    _targetController = TextEditingController(text: _config.target);
    _portsController = TextEditingController(text: _config.portsExpression);
    _urlController = TextEditingController(text: _config.urlTemplate);
    _concurrencyController = TextEditingController(
      text: '${_config.concurrency}',
    );
    _timeoutController = TextEditingController(text: '${_config.timeoutMs}');
  }

  @override
  void dispose() {
    _targetController.dispose();
    _portsController.dispose();
    _urlController.dispose();
    _concurrencyController.dispose();
    _timeoutController.dispose();
    super.dispose();
  }

  void _emit(ScanConfig next) {
    setState(() => _config = next);
    widget.onChanged(next);
  }

  void _applyPreset(ScanPreset preset) {
    final next = _config.applyPreset(preset);
    _concurrencyController.text = '${next.concurrency}';
    _timeoutController.text = '${next.timeoutMs}';
    _emit(next);
  }

  void _applyPorts(String value) {
    _portsController.text = value;
    _emit(_config.copyWith(portsExpression: value));
  }

  Future<void> _toggleInsecure(bool value) async {
    if (value) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.security_rounded),
          title: const Text('跳过 TLS 证书校验？'),
          content: const Text(
            '开启后将无法验证服务器证书真实性，容易受到中间人攻击。'
            '仅建议用于自签名证书的内网/测试环境。',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('仍然开启'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    _emit(_config.copyWith(insecureTls: value));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final validation = ConfigValidator.validate(_config);
    final isUrl = _config.mode == ScanMode.url;
    final enabled = !widget.isRunning;
    final targetError = _targetController.text.trim().isEmpty
        ? null
        : validation.targetError;
    final portsError = _portsController.text.trim().isEmpty
        ? null
        : validation.portsError;
    final tasks = ScanPlanner.count(_config);

    return SectionCard(
      title: '扫描配置',
      subtitle: '设置目标、模式与端口，然后开始扫描',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _targetController,
            enabled: enabled,
            autocorrect: false,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: '目标',
              hintText: 'example.com 或 192.168.1.10',
              prefixIcon: const Icon(Icons.dns_outlined, size: 20),
              errorText: targetError,
            ),
            onChanged: (value) => _emit(_config.copyWith(target: value)),
          ),
          const SizedBox(height: 14),
          Text(
            '模式',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ScanMode.values.map((mode) {
              final supported = PlatformProfile.supportsMode(mode.name);
              final selected = _config.mode == mode;
              return ChoiceChip(
                selected: selected,
                showCheckmark: false,
                avatar: mode == ScanMode.url
                    ? Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: selected
                            ? theme.colorScheme.onSecondaryContainer
                            : AppTheme.openFiltered,
                      )
                    : null,
                label: Text(
                  mode == ScanMode.url ? '${mode.label} · 推荐' : mode.label,
                ),
                tooltip: supported
                    ? mode.description
                    : '浏览器安全限制：Web 端仅支持 URL 探测',
                onSelected: (!enabled || !supported)
                    ? null
                    : (_) => _emit(_config.copyWith(mode: mode)),
              );
            }).toList(),
          ),
          if (PlatformProfile.isWeb) ...<Widget>[
            const SizedBox(height: 10),
            const InfoBanner(
              icon: Icons.public_off_rounded,
              text: 'Web 端受浏览器沙箱限制，仅支持 URL 探测；跨域目标需要在服务端允许 CORS。',
            ),
          ],
          const SizedBox(height: 14),
          Text(
            '连接预设',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          SegmentedButton<ScanPreset>(
            showSelectedIcon: false,
            segments: ScanPreset.values
                .map(
                  (preset) => ButtonSegment<ScanPreset>(
                    value: preset,
                    label: Text(preset.label),
                    tooltip: preset.description,
                  ),
                )
                .toList(),
            selected: <ScanPreset>{_config.preset},
            onSelectionChanged: enabled
                ? (selection) => _applyPreset(selection.first)
                : null,
          ),
          const SizedBox(height: 6),
          Text(
            _config.preset.description,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _portsController,
            enabled: enabled,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: '端口',
              hintText: '22,80,443 或 1-1024',
              helperText: isUrl ? 'URL 模板含 {port} 时使用此端口列表' : null,
              errorText: portsError,
              prefixIcon: const Icon(Icons.numbers_rounded, size: 20),
              suffixIcon: PopupMenuButton<PortPresetEntry>(
                tooltip: '常用端口',
                icon: const Icon(Icons.expand_more_rounded),
                enabled: enabled,
                onSelected: (entry) => _applyPorts(entry.value),
                itemBuilder: (context) => ExampleLibrary.portPresets
                    .map(
                      (entry) => PopupMenuItem<PortPresetEntry>(
                        value: entry,
                        child: Text('${entry.label}  ·  ${entry.value}'),
                      ),
                    )
                    .toList(),
              ),
            ),
            onChanged: (value) =>
                _emit(_config.copyWith(portsExpression: value)),
          ),
          if (isUrl) ...<Widget>[
            const SizedBox(height: 14),
            TextField(
              controller: _urlController,
              enabled: enabled,
              autocorrect: false,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'URL 模板（可选）',
                hintText: 'https://example.com:{port}/api',
                helperText: '含 {port} 时按端口展开；留空则根据目标自动生成',
                errorText: validation.urlError,
                prefixIcon: const Icon(Icons.link_rounded, size: 20),
              ),
              onChanged: (value) => _emit(_config.copyWith(urlTemplate: value)),
            ),
          ],
          const SizedBox(height: 8),
          Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 6),
              leading: const Icon(Icons.tune_rounded, size: 20),
              title: const Text('高级参数'),
              subtitle: Text(
                '并发 ${_config.concurrency} · 超时 ${_config.timeoutMs}ms · '
                '重试 ${_config.retries}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _concurrencyController,
                        enabled: enabled,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: '并发数',
                          helperText: '1-5000',
                        ),
                        onChanged: (value) {
                          final parsed = int.tryParse(value);
                          if (parsed == null) return;
                          _emit(_config.copyWith(concurrency: parsed));
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _timeoutController,
                        enabled: enabled,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: '超时',
                          suffixText: 'ms',
                          helperText: '100-60000',
                        ),
                        onChanged: (value) {
                          final parsed = int.tryParse(value);
                          if (parsed == null) return;
                          _emit(_config.copyWith(timeoutMs: parsed));
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                InputDecorator(
                  decoration: const InputDecoration(labelText: '超时重试次数'),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      isDense: true,
                      isExpanded: true,
                      value: _config.retries,
                      onChanged: enabled
                          ? (value) {
                              if (value == null) return;
                              _emit(_config.copyWith(retries: value));
                            }
                          : null,
                      items: const <DropdownMenuItem<int>>[
                        DropdownMenuItem(value: 0, child: Text('不重试')),
                        DropdownMenuItem(value: 1, child: Text('重试 1 次（推荐）')),
                        DropdownMenuItem(value: 2, child: Text('重试 2 次')),
                        DropdownMenuItem(value: 3, child: Text('重试 3 次')),
                      ],
                    ),
                  ),
                ),
                if (isUrl) ...<Widget>[
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '请求方法',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const <ButtonSegment<String>>[
                      ButtonSegment(value: 'HEAD', label: Text('HEAD')),
                      ButtonSegment(value: 'GET', label: Text('GET')),
                    ],
                    selected: <String>{_config.httpMethod},
                    onSelectionChanged: enabled
                        ? (selection) => _emit(
                            _config.copyWith(httpMethod: selection.first),
                          )
                        : null,
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('跟随重定向'),
                    subtitle: const Text('默认关闭，保留真实 3xx 状态码'),
                    value: _config.followRedirects,
                    onChanged: enabled
                        ? (value) =>
                              _emit(_config.copyWith(followRedirects: value))
                        : null,
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('跳过 TLS 证书校验'),
                    subtitle: const Text('仅用于自签名证书或测试环境'),
                    value: _config.insecureTls,
                    onChanged: enabled ? _toggleInsecure : null,
                  ),
                  if (_config.insecureTls)
                    const InfoBanner(
                      icon: Icons.warning_amber_rounded,
                      color: AppTheme.openFiltered,
                      text: '已关闭证书校验，请确认目标可信。',
                    ),
                ],
                if (validation.advancedError != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    validation.advancedError!,
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _config.mode == ScanMode.url
                ? '将探测 $tasks 个 URL · 并发 ${_config.concurrency} · '
                      '超时 ${_config.timeoutMs}ms'
                : '将探测 $tasks 个任务 · 并发 ${_config.concurrency} · '
                      '超时 ${_config.timeoutMs}ms',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (widget.formError != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              widget.formError!,
              style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
            ),
          ],
          const SizedBox(height: 14),
          if (widget.isRunning)
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.icon(
                    onPressed: null,
                    icon: const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    label: const Text('扫描中…'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: widget.onCancel,
                    icon: const Icon(Icons.stop_rounded, size: 18),
                    label: const Text('取消'),
                  ),
                ),
              ],
            )
          else
            FilledButton.icon(
              onPressed: validation.isValid ? widget.onStart : null,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('开始扫描'),
            ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: widget.isRunning ? null : widget.onOpenExamples,
              icon: const Icon(Icons.auto_awesome_rounded, size: 16),
              label: const Text('查看内置示例'),
            ),
          ),
        ],
      ),
    );
  }
}
