// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/strings.dart';
import '../../services/rss/sync_failure_log.dart';

import 'dart:io';

import '../../core/app_paths.dart';
import '../../models/feed_source.dart';
import '../../state/app_store.dart';
import '../../state/scope.dart';
import '../../services/translate/translation_providers.dart';
import '../../state/translation_settings.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/panel.dart';
import '../../widgets/status_dot.dart';
import '../about/about_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStore store = SignalisScope.watch(context);
    return ListView(
      key: const ValueKey<String>('settings-page'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        4,
        AppSpacing.page,
        AppSpacing.page,
      ),
      children: <Widget>[
        PageHeader(
          title: AppStrings.ofContext(context).settingsTitle,
          subtitle: AppStrings.ofContext(context).settingsSubtitle,
        ),
        SignalisPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SectionHeader(
                title: AppStrings.ofContext(context).sources,
                subtitle: store.usingLiveData
                    ? '启用中的 RSS/Atom 源会按顺序抓取；支持 ETag/Last-Modified 增量更新'
                    : '内置演示源；点击“扫描信号”抓取真实 RSS，演示数据会被替换',
                trailing: Wrap(
                  spacing: 8,
                  children: <Widget>[
                    FilledButton.tonalIcon(
                      onPressed: store.scanning ? null : store.syncSources,
                      icon: Icon(
                        store.scanning ? Icons.sync : Icons.refresh,
                        size: 16,
                      ),
                      label: Text(store.scanning
                          ? AppStrings.ofContext(context).syncing
                          : AppStrings.ofContext(context).syncAll),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _showAddSource(context, store),
                      icon: Icon(Icons.add, size: 16),
                      label: Text(AppStrings.ofContext(context).addSource),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'OPML',
                      onSelected: (String value) =>
                          _handleOpml(context, store, value),
                      itemBuilder: (BuildContext context) =>
                          const <PopupMenuEntry<String>>[
                        PopupMenuItem<String>(
                          value: 'import',
                          child: Text('导入 OPML'),
                        ),
                        PopupMenuItem<String>(
                          value: 'export',
                          child: Text('导出 OPML'),
                        ),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.panelBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(Icons.rss_feed, size: 15),
                            const SizedBox(width: 6),
                            Text('OPML', style: AppType.meta),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (store.lastSyncError != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  store.lastSyncError!,
                  style: AppType.meta.copyWith(color: AppColors.amber),
                ),
              ],
              if (store.lastCacheSaveAt != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  '离线缓存已保存：${store.lastCacheSaveAt}',
                  style: AppType.meta,
                ),
              ],
              const SizedBox(height: 8),
              for (final FeedSource source in store.sources)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: <Widget>[
                      StatusDot(health: source.health),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              source.name,
                              style: AppType.body.copyWith(fontSize: 13.5),
                            ),
                            Text(
                              '${source.category} · ${source.kind.name.toUpperCase()} · 今日 ${source.articlesToday} 条',
                              style: AppType.meta,
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: source.enabled,
                        onChanged: (_) => store.toggleSource(source.id),
                      ),
                      IconButton(
                        tooltip: AppStrings.ofContext(context).deleteSource,
                        onPressed: () => store.removeSource(source.id),
                        icon: const Icon(Icons.delete_outline, size: 16),
                        color: AppColors.mutedSteel,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (store.syncFailures.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          SignalisPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SectionHeader(
                  title: AppStrings.ofContext(context).syncFailures,
                  subtitle: AppStrings.ofContext(context).syncFailuresHint,
                  trailing: TextButton(
                    onPressed: store.clearSyncFailures,
                    child: Text(AppStrings.ofContext(context).clearAll),
                  ),
                ),
                const SizedBox(height: 6),
                for (final SyncFailure failure in store.syncFailures)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.error_outline,
                            size: 15, color: AppColors.amber),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                failure.sourceName,
                                style: AppType.body.copyWith(fontSize: 13),
                              ),
                              Text(
                                '${failure.message} · ${formatRelativeTime(failure.at)}'
                                '${failure.retryCount > 0 ? ' · ${AppStrings.ofContext(context).retry} ${failure.retryCount}' : ''}',
                                style: AppType.meta,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: store.retryingSourceId == failure.sourceId
                              ? null
                              : () => store.retrySource(failure.sourceId),
                          child: Text(
                            store.retryingSourceId == failure.sourceId
                                ? AppStrings.ofContext(context).retrying
                                : AppStrings.ofContext(context).retry,
                            style: AppType.meta,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        SignalisPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SectionHeader(
                title: AppStrings.ofContext(context).translationAi,
                subtitle: '翻译 Provider、目标语言与密钥（Phase 3）',
              ),
              const SizedBox(height: 6),
              _TranslationControls(store: store),
              _AiKeyField(store: store),
              _GitHubTokenField(store: store),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SignalisPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SectionHeader(
                title: AppStrings.ofContext(context).storageSecurity,
                subtitle: '本地优先；密钥不写入普通 JSON',
              ),
              const SizedBox(height: 10),
              Text(
                AppPaths.isDurable
                    ? '数据目录：${AppPaths.dataDirectory.path}\n缓存文件：signalis-cache.json'
                    : '当前平台使用临时目录（Phase 8 接入持久化目录）',
                style: AppType.meta,
              ),
              const SizedBox(height: 6),
              Text(
                store.usingLiveData
                    ? '文章来自真实 RSS 抓取并已写入本地缓存；断网时自动加载上次快照。'
                    : '文章与设置当前来自演示数据；点击“扫描信号”或“同步全部”接入真实 RSS。',
                style: AppType.bodyMuted,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => _exportFullBackup(context, store),
                    icon: const Icon(Icons.archive_outlined, size: 16),
                    label: Text(AppStrings.ofContext(context).fullBackup),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _importFullBackup(context, store),
                    icon: const Icon(Icons.unarchive_outlined, size: 16),
                    label: Text(AppStrings.ofContext(context).restoreBackup),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SignalisPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              ListTile(
                leading: const Icon(
                  Icons.info_outline,
                  color: AppColors.iceCyan,
                  size: 20,
                ),
                title: const Text('关于 SIGNALIS', style: AppType.body),
                subtitle: const Text(
                  '品牌信息、版本与许可',
                  style: AppType.meta,
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.mutedSteel,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext context) => const AboutPage(),
                  ),
                ),
              ),
              const Divider(height: 1, color: AppColors.panelBorder),
              ListTile(
                leading: const Icon(
                  Icons.translate,
                  color: AppColors.iceCyan,
                  size: 20,
                ),
                title: Text(
                  AppStrings.ofContext(context).languageLabel,
                  style: AppType.body,
                ),
                trailing: SegmentedButton<AppLanguage>(
                  showSelectedIcon: false,
                  segments: const <ButtonSegment<AppLanguage>>[
                    ButtonSegment<AppLanguage>(
                      value: AppLanguage.zh,
                      label: Text('中文'),
                    ),
                    ButtonSegment<AppLanguage>(
                      value: AppLanguage.en,
                      label: Text('EN'),
                    ),
                  ],
                  selected: <AppLanguage>{store.language},
                  onSelectionChanged: (Set<AppLanguage> selection) =>
                      store.setLanguage(selection.first),
                ),
              ),
              const Divider(height: 1, color: AppColors.panelBorder),
              ListTile(
                leading: const Icon(
                  Icons.dark_mode_outlined,
                  color: AppColors.mutedSteel,
                  size: 20,
                ),
                title: Text(AppStrings.ofContext(context).appearance,
                    style: AppType.body),
                subtitle: Text(AppStrings.ofContext(context).darkThemeHint,
                    style: AppType.meta),
              ),
              const Divider(height: 1, color: AppColors.panelBorder),
              ListTile(
                leading: const Icon(
                  Icons.terminal,
                  color: AppColors.mutedSteel,
                  size: 20,
                ),
                title: Text(AppStrings.ofContext(context).buildInfo,
                    style: AppType.body),
                subtitle: Text(
                  'SIGNALIS 1.0.0+1 · Flutter 3.50.1 · Phase 1',
                  style: AppType.meta,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TranslationControls extends StatefulWidget {
  const _TranslationControls({required this.store});

  final AppStore store;

  @override
  State<_TranslationControls> createState() => _TranslationControlsState();
}

class _TranslationControlsState extends State<_TranslationControls> {
  TextEditingController? _keyController;
  TextEditingController? _endpointController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _keyController ??= TextEditingController();
    _endpointController ??= TextEditingController(
      text: widget.store.translationSettings.endpoint,
    );
  }

  @override
  void dispose() {
    _keyController?.dispose();
    _endpointController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TranslationSettings settings = widget.store.translationSettings;
    final TranslationProviderInfo current =
        AppStore.translationProviders.firstWhere(
      (TranslationProviderInfo info) => info.id == settings.providerId,
      orElse: () => AppStore.translationProviders.first,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.translate,
                size: 19,
                color: AppColors.mutedSteel,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('翻译引擎', style: AppType.body),
                    Text(
                      settings.lastError == null
                          ? '自动识别语言 · 双语阅读 · 缓存与队列'
                          : settings.lastError!,
                      style: AppType.meta.copyWith(
                        color: settings.lastError == null
                            ? AppColors.mutedSteel
                            : AppColors.amber,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: <Widget>[
              SizedBox(
                width: 250,
                child: DropdownButtonFormField<String>(
                  initialValue: settings.providerId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Provider',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: AppStore.translationProviders
                      .map(
                        (TranslationProviderInfo info) =>
                            DropdownMenuItem<String>(
                          value: info.id,
                          child: Text(
                            info.name,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.body.copyWith(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (String? value) {
                    if (value != null) {
                      widget.store.setTranslationProvider(value);
                    }
                  },
                ),
              ),
              SizedBox(
                width: 150,
                child: DropdownButtonFormField<String>(
                  initialValue: settings.targetLanguage,
                  decoration: const InputDecoration(
                    labelText: '目标语言',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: TranslationLanguage.values
                      .map(
                        (TranslationLanguage language) =>
                            DropdownMenuItem<String>(
                          value: language.name,
                          child: Text(
                            language.label,
                            style: AppType.body.copyWith(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (String? value) {
                    if (value != null) {
                      widget.store.setTranslationTarget(value);
                    }
                  },
                ),
              ),
            ],
          ),
          if (current.requiresEndpoint) ...<Widget>[
            const SizedBox(height: 10),
            TextField(
              controller: _endpointController,
              style: AppType.body.copyWith(fontSize: 13),
              onSubmitted: widget.store.setTranslationEndpoint,
              decoration: const InputDecoration(
                labelText: 'Endpoint',
                hintText: 'https://your-endpoint',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ],
          if (current.requiresKey) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _keyController,
                    obscureText: true,
                    style: AppType.body.copyWith(fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'API Key（仅写入安全存储接口）',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.tonal(
                  onPressed: () async {
                    final String value = _keyController?.text.trim() ?? '';
                    if (value.isEmpty) {
                      return;
                    }
                    await widget.store.saveTranslationSecret(current.id, value);
                    _keyController?.clear();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('密钥已保存'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  child: const Text('保存'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _GitHubTokenField extends StatefulWidget {
  const _GitHubTokenField({required this.store});

  final AppStore store;

  @override
  State<_GitHubTokenField> createState() => _GitHubTokenFieldState();
}

class _GitHubTokenFieldState extends State<_GitHubTokenField> {
  final TextEditingController _controller = TextEditingController();
  bool _hasToken = false;

  @override
  void initState() {
    super.initState();
    widget.store.loadGitHubToken().then((String? token) {
      if (mounted) {
        setState(() => _hasToken = token != null && token.isNotEmpty);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.key_outlined,
                  size: 19, color: AppColors.mutedSteel),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('GitHub Token', style: AppType.body),
                    Text(
                      _hasToken ? '已配置（只写入安全存储接口）' : '未配置：使用匿名限额（60 次/小时）',
                      style: AppType.meta,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _controller,
                  obscureText: true,
                  style: AppType.body.copyWith(fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'ghp_…（可选）',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.tonal(
                onPressed: () async {
                  final String value = _controller.text.trim();
                  if (value.isEmpty) {
                    return;
                  }
                  await widget.store.saveGitHubToken(value);
                  _controller.clear();
                  if (mounted) {
                    setState(() => _hasToken = true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('GitHub Token 已保存'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                child: const Text('保存'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AiKeyField extends StatefulWidget {
  const _AiKeyField({required this.store});

  final AppStore store;

  @override
  State<_AiKeyField> createState() => _AiKeyFieldState();
}

class _AiKeyFieldState extends State<_AiKeyField> {
  final TextEditingController _controller = TextEditingController();
  bool _hasKey = false;

  @override
  void initState() {
    super.initState();
    widget.store.loadAiSecret().then((String? key) {
      if (mounted) {
        setState(() => _hasKey = key != null && key.isNotEmpty);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.auto_awesome,
                  size: 19, color: AppColors.mutedSteel),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('AI Engine', style: AppType.body),
                    Text(
                      _hasKey
                          ? 'OpenAI 兼容接口 · 已配置密钥'
                          : '未配置：使用本地抽取式摘要（${widget.store.aiProviderName}）',
                      style: AppType.meta,
                    ),
                    Text(
                      '今日调用 ${widget.store.aiCallsToday}/'
                      '${widget.store.aiDailyLimit}'
                      '${widget.store.aiSkippedForBudget > 0 ? ' · 预算保护跳过 ${widget.store.aiSkippedForBudget} 次' : ''}',
                      style: AppType.meta.copyWith(
                        color: AppColors.mutedSteel,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _controller,
                  obscureText: true,
                  style: AppType.body.copyWith(fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'AI API Key（OpenAI 兼容，可选）',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.tonal(
                onPressed: () async {
                  final String value = _controller.text.trim();
                  if (value.isEmpty) {
                    return;
                  }
                  await widget.store.saveAiSecret(value);
                  await widget.store.configureAiProvider();
                  _controller.clear();
                  if (mounted) {
                    setState(() => _hasKey = true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('AI 密钥已保存'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
                child: const Text('保存'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _showAddSource(BuildContext context, AppStore store) async {
  final TextEditingController name = TextEditingController();
  final TextEditingController url = TextEditingController();
  final TextEditingController category = TextEditingController(text: '科技');
  String? error;
  final bool? added = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) => AlertDialog(
        backgroundColor: AppColors.deepSpace,
        title: Text('添加订阅源', style: AppType.section),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: name,
                style: AppType.body,
                decoration: const InputDecoration(
                  labelText: '名称',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: url,
                style: AppType.body,
                decoration: const InputDecoration(
                  labelText: 'RSS/Atom URL',
                  hintText: 'https://example.com/feed.xml',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: category,
                style: AppType.body,
                decoration: const InputDecoration(
                  labelText: '分类',
                  border: OutlineInputBorder(),
                ),
              ),
              if (error != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: AppType.meta.copyWith(color: AppColors.amber),
                ),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final bool ok = store.addSource(
                name: name.text,
                url: url.text,
                category:
                    category.text.trim().isEmpty ? '未分类' : category.text.trim(),
              );
              if (!ok) {
                setState(() => error = 'URL 无效或已存在');
                return;
              }
              Navigator.of(context).pop(true);
            },
            child: const Text('添加'),
          ),
        ],
      ),
    ),
  );
  name.dispose();
  url.dispose();
  category.dispose();
  if (added == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('订阅源已添加'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

Future<void> _handleOpml(
  BuildContext context,
  AppStore store,
  String action,
) async {
  if (action == 'export') {
    final String opml = store.exportOpml();
    final Directory dir = Directory('${AppPaths.dataDirectory.path}/exports');
    await dir.create(recursive: true);
    final File file = File(
      '${dir.path}/signalis-sources-${DateTime.now().millisecondsSinceEpoch}.opml',
    );
    await file.writeAsString(opml, flush: true);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已导出：${file.path}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return;
  }
  final TextEditingController controller = TextEditingController();
  final TextEditingController pathController = TextEditingController();
  String? error;
  final int? added = await showDialog<int>(
    context: context,
    builder: (BuildContext context) => StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) => AlertDialog(
        backgroundColor: AppColors.deepSpace,
        title: Text('导入 OPML', style: AppType.section),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: pathController,
                      style: AppType.body.copyWith(fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'OPML 文件路径（桌面）',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () async {
                      final File file = File(pathController.text.trim());
                      if (!await file.exists()) {
                        setState(() => error = '文件不存在');
                        return;
                      }
                      controller.text = await file.readAsString();
                      setState(() => error = null);
                    },
                    child: const Text('读取'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: controller,
                maxLines: 8,
                minLines: 4,
                style: AppType.body.copyWith(
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
                decoration: const InputDecoration(
                  labelText: '或直接粘贴 OPML 内容',
                  border: OutlineInputBorder(),
                ),
              ),
              if (error != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: AppType.meta.copyWith(color: AppColors.amber),
                ),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final int count = store.importOpml(controller.text);
              if (count == 0) {
                setState(() => error = '未发现新的有效订阅源');
                return;
              }
              Navigator.of(context).pop(count);
            },
            child: const Text('导入'),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
  pathController.dispose();
  if (added != null && added > 0 && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已导入 $added 个订阅源'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

Future<void> _exportFullBackup(BuildContext context, AppStore store) async {
  try {
    final String path = await store.exportFullBackup();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${AppStrings.ofContext(context).backupDone}: $path'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

Future<void> _importFullBackup(BuildContext context, AppStore store) async {
  final TextEditingController pathController = TextEditingController();
  final TextEditingController content = TextEditingController();
  String? error;
  final int? restored = await showDialog<int>(
    context: context,
    builder: (BuildContext context) => StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) => AlertDialog(
        backgroundColor: AppColors.deepSpace,
        title: Text(
          AppStrings.ofContext(context).restoreBackup,
          style: AppType.section,
        ),
        content: SizedBox(
          width: 560,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: pathController,
                      style: AppType.body.copyWith(fontSize: 13),
                      decoration: InputDecoration(
                        labelText: AppStrings.ofContext(context).restoreBackup,
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () async {
                      final File file = File(pathController.text.trim());
                      if (!await file.exists()) {
                        setState(() =>
                            error = AppStrings.ofContext(context).fileNotFound);
                        return;
                      }
                      content.text = await file.readAsString();
                      setState(() => error = null);
                    },
                    child: Text(AppStrings.ofContext(context).openFile),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: content,
                maxLines: 6,
                minLines: 4,
                style: AppType.body
                    .copyWith(fontFamily: 'monospace', fontSize: 12),
                decoration: const InputDecoration(
                  labelText: '或粘贴备份 JSON',
                  border: OutlineInputBorder(),
                ),
              ),
              if (error != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: AppType.meta.copyWith(color: AppColors.amber),
                ),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppStrings.ofContext(context).cancel),
          ),
          FilledButton(
            onPressed: () async {
              final int? count = await store.importFullBackup(content.text);
              if (count == null) {
                setState(
                    () => error = AppStrings.ofContext(context).invalidBackup);
                return;
              }
              if (context.mounted) {
                Navigator.of(context).pop(count);
              }
            },
            child: Text(AppStrings.ofContext(context).restoreBackup),
          ),
        ],
      ),
    ),
  );
  pathController.dispose();
  content.dispose();
  if (restored != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text('${AppStrings.ofContext(context).restoreDone} ($restored)'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
