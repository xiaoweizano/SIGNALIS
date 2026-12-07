// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/language_scope.dart';
import '../../core/strings.dart';

import '../../models/article.dart';
import '../../models/briefing.dart';
import '../../services/briefing/briefing_store.dart';
import '../../state/app_store.dart';
import '../../state/scope.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/panel.dart';

class BriefingPage extends StatefulWidget {
  const BriefingPage({super.key});

  @override
  State<BriefingPage> createState() => _BriefingPageState();
}

class _BriefingPageState extends State<BriefingPage> {
  bool _aiLoading = false;
  String? _statusMessage;

  @override
  Widget build(BuildContext context) {
    final AppStore store = SignalisScope.watch(context);
    final List<Briefing> briefings = store.allBriefings;
    final Briefing? selected = store.latestBriefing;

    return ListView(
      key: const ValueKey<String>('briefing-page'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.page,
        AppSpacing.page,
        AppSpacing.page,
      ),
      children: <Widget>[
        PageHeader(
          title: AppStrings.ofContext(context).briefingTitle,
          subtitle: AppStrings.ofContext(context).briefingSubtitle,
          actions: <Widget>[
            OutlinedButton.icon(
              onPressed: () => _generateRule(context, store),
              icon: const Icon(Icons.rule, size: 16),
              label: Text(AppStrings.ofContext(context).generateRule),
            ),
            FilledButton.tonalIcon(
              onPressed: _aiLoading ? null : () => _generateAi(context, store),
              icon: Icon(_aiLoading ? Icons.hourglass_top : Icons.auto_awesome,
                  size: 16),
              label: Text(_aiLoading
                  ? AppStrings.ofContext(context).aiGenerating
                  : AppStrings.ofContext(context).generateAi),
            ),
          ],
        ),
        if (_statusMessage != null) ...<Widget>[
          SignalisPanel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: <Widget>[
                const Icon(Icons.check_circle_outline,
                    size: 16, color: AppColors.success),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_statusMessage!, style: AppType.meta),
                ),
                IconButton(
                  onPressed: () => setState(() => _statusMessage = null),
                  icon: const Icon(Icons.close, size: 15),
                  color: AppColors.mutedSteel,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (selected == null)
          SignalEmptyState(
            icon: Icons.article_outlined,
            title: AppStrings.ofContext(context).noBriefing,
            message: '选择“规则生成”从今日高置信信号生成日报，或使用 AI 生成综述。'
                '未配置 AI 密钥时会使用本地抽取式摘要。',
            actionLabel: AppStrings.ofContext(context).generateNow,
            onAction: () {
              store.generateBriefing();
            },
          )
        else
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool wide = constraints.maxWidth >= 1050;
              final Widget editor = _BriefingEditor(
                key: ValueKey<String>(selected.id),
                store: store,
                briefing: selected,
                onStatus: (String message) =>
                    setState(() => _statusMessage = message),
              );
              final Widget archive = _BriefingArchive(
                briefings: briefings,
                selectedId: selected.id,
                onSelect: (Briefing briefing) {
                  // Latest is shown by default; archive selection is read-only
                  // in this iteration and opens a preview dialog instead.
                  _showPreview(context, briefing);
                },
              );
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(flex: 3, child: editor),
                    const SizedBox(width: 16),
                    SizedBox(width: 300, child: archive),
                  ],
                );
              }
              return Column(
                children: <Widget>[
                  editor,
                  const SizedBox(height: 16),
                  archive,
                ],
              );
            },
          ),
      ],
    );
  }

  Future<void> _generateRule(BuildContext context, AppStore store) async {
    await store.generateBriefing();
    if (mounted) {
      setState(() =>
          _statusMessage = AppStrings.ofContext(context).generatedRuleMsg);
    }
  }

  Future<void> _generateAi(BuildContext context, AppStore store) async {
    setState(() => _aiLoading = true);
    try {
      final Briefing briefing = await store.generateAiBriefing();
      if (mounted) {
        setState(() {
          _statusMessage =
              briefing.kind == BriefingKind.ai ? '已生成 AI 日报。' : '已生成日报。';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _statusMessage =
            '${AppStrings.ofContext(context).aiFailed}: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _aiLoading = false);
      }
    }
  }

  void _showPreview(BuildContext context, Briefing briefing) {
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        backgroundColor: AppColors.deepSpace,
        title: Text(briefing.title, style: AppType.section),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Text(briefing.markdown, style: AppType.bodyMuted),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppStrings.ofContext(context).close),
          ),
        ],
      ),
    );
  }
}

class _BriefingEditor extends StatefulWidget {
  const _BriefingEditor({
    super.key,
    required this.store,
    required this.briefing,
    required this.onStatus,
  });

  final AppStore store;
  final Briefing briefing;
  final void Function(String message) onStatus;

  @override
  State<_BriefingEditor> createState() => _BriefingEditorState();
}

class _BriefingEditorState extends State<_BriefingEditor> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.briefing.markdown);
  bool _editing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addSignal(BuildContext context) async {
    final TextEditingController query = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          final String q = query.text.trim().toLowerCase();
          final List<Article> matches = widget.store.articles
              .where((Article article) =>
                  q.isEmpty || article.title.toLowerCase().contains(q))
              .take(12)
              .toList();
          return AlertDialog(
            backgroundColor: AppColors.deepSpace,
            title: Text(AppStrings.ofContext(context).addSignalToBriefing,
                style: AppType.section),
            content: SizedBox(
              width: 560,
              height: 420,
              child: Column(
                children: <Widget>[
                  TextField(
                    controller: query,
                    style: AppType.body.copyWith(fontSize: 13),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: AppStrings.ofContext(context).searchTitles,
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (BuildContext context, int index) {
                        final Article article = matches[index];
                        return ListTile(
                          dense: true,
                          title: Text(
                            article.title,
                            style: AppType.body.copyWith(fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle:
                              Text(article.sourceName, style: AppType.meta),
                          onTap: () {
                            widget.store.appendArticleToBriefing(
                              widget.briefing.id,
                              article,
                            );
                            widget.onStatus(AppStrings.ofContext(context)
                                .appendedMsg(article.title));
                            Navigator.of(context).pop();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(AppStrings.ofContext(context).close),
              ),
            ],
          );
        },
      ),
    );
    query.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Briefing briefing = widget.briefing;
    return SignalisPanel(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                briefing.kind == BriefingKind.ai
                    ? Icons.auto_awesome
                    : Icons.rule,
                size: 17,
                color: AppColors.iceCyan,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(briefing.title, style: AppType.section),
              ),
              _StatusChip(status: briefing.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.ofContext(context)
                .metaLine(briefing.articleIds.length, '${briefing.createdAt}'),
            style: AppType.meta,
          ),
          const SizedBox(height: 16),
          if (_editing)
            TextField(
              controller: _controller,
              maxLines: null,
              minLines: 18,
              style:
                  AppType.body.copyWith(fontFamily: 'monospace', fontSize: 13),
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: AppStrings.ofContext(context).markdownEditor,
              ),
            )
          else
            _MarkdownLite(text: briefing.markdown),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              if (_editing) ...<Widget>[
                FilledButton.tonalIcon(
                  onPressed: () {
                    widget.store.updateBriefingMarkdown(
                      briefing.id,
                      _controller.text,
                    );
                    setState(() => _editing = false);
                    widget.onStatus(AppStrings.ofContext(context).editSaved);
                  },
                  icon: const Icon(Icons.save_outlined, size: 16),
                  label: Text(AppStrings.ofContext(context).save),
                ),
                OutlinedButton(
                  onPressed: () {
                    _controller.text = briefing.markdown;
                    setState(() => _editing = false);
                  },
                  child: Text(AppStrings.ofContext(context).cancel),
                ),
              ] else ...<Widget>[
                OutlinedButton.icon(
                  onPressed: () => setState(() => _editing = true),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(AppStrings.ofContext(context).edit),
                ),
                OutlinedButton.icon(
                  onPressed: () => _addSignal(context),
                  icon: const Icon(Icons.playlist_add, size: 16),
                  label: Text(AppStrings.ofContext(context).appendSignal),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    widget.store.publishBriefing(briefing.id);
                    widget.onStatus(AppStrings.ofContext(context).publishedMsg);
                  },
                  icon: const Icon(Icons.public, size: 16),
                  label: Text(AppStrings.ofContext(context).publish),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    widget.store.archiveBriefing(briefing.id);
                    widget.onStatus(AppStrings.ofContext(context).archivedMsg);
                  },
                  icon: const Icon(Icons.archive_outlined, size: 16),
                  label: Text(AppStrings.ofContext(context).archive),
                ),
                PopupMenuButton<ExportFormat>(
                  tooltip: '导出',
                  onSelected: (ExportFormat format) async {
                    final String path =
                        await widget.store.exportBriefing(briefing, format);
                    if (context.mounted) {
                      widget.onStatus(
                          AppStrings.ofContext(context).exportedTo(path));
                    }
                  },
                  itemBuilder: (BuildContext context) => ExportFormat.values
                      .map(
                        (ExportFormat format) => PopupMenuItem<ExportFormat>(
                          value: format,
                          child: Text(AppStrings.ofContext(context)
                              .exportFormat(format.name)),
                        ),
                      )
                      .toList(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.panelBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(Icons.ios_share, size: 16),
                        const SizedBox(width: 8),
                        Text(AppStrings.ofContext(context).export,
                            style: AppType.meta),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final BriefingStatus status;

  @override
  Widget build(BuildContext context) {
    final String languageCode = AppLanguageScope.languageOf(context).code;
    final (String label, Color color) = switch (status) {
      BriefingStatus.draft => (status.labelFor(languageCode), AppColors.amber),
      BriefingStatus.published => (
          status.labelFor(languageCode),
          AppColors.success
        ),
      BriefingStatus.archived => (
          status.labelFor(languageCode),
          AppColors.mutedSteel
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Text(label, style: AppType.label.copyWith(color: color)),
    );
  }
}

class _BriefingArchive extends StatelessWidget {
  const _BriefingArchive({
    required this.briefings,
    required this.selectedId,
    required this.onSelect,
  });

  final List<Briefing> briefings;
  final String selectedId;
  final void Function(Briefing briefing) onSelect;

  @override
  Widget build(BuildContext context) {
    return SignalisPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: AppStrings.ofContext(context).archiveTitle,
            subtitle: AppStrings.ofContext(context).archiveSubtitle,
          ),
          const SizedBox(height: 10),
          if (briefings.isEmpty)
            Text(AppStrings.ofContext(context).noArchiveItem,
                style: AppType.meta)
          else
            for (final Briefing briefing in briefings)
              InkWell(
                onTap: () => onSelect(briefing),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        briefing.id == selectedId
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        size: 14,
                        color: briefing.id == selectedId
                            ? AppColors.iceCyan
                            : AppColors.mutedSteel,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          briefing.title,
                          style: AppType.body.copyWith(fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        briefing.status.name,
                        style: AppType.label,
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// Minimal markdown renderer used by the briefing editor preview.
class _MarkdownLite extends StatelessWidget {
  const _MarkdownLite({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final List<Widget> widgets = <Widget>[];
    for (final String raw in text.split('\n')) {
      final String line = raw.trimRight();
      if (line.trim().isEmpty) {
        widgets.add(const SizedBox(height: 8));
      } else if (line.startsWith('### ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(line.substring(4), style: AppType.cardTitle),
        ));
      } else if (line.startsWith('## ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 6),
          child: Text(line.substring(3), style: AppType.section),
        ));
      } else if (line.startsWith('# ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(line.substring(2), style: AppType.pageTitle),
        ));
      } else if (line == '---') {
        widgets.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Container(height: 1, color: AppColors.panelBorder),
        ));
      } else if (line.startsWith('> ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            line.substring(2),
            style: AppType.bodyMuted.copyWith(color: AppColors.iceCyan),
          ),
        ));
      } else {
        widgets.add(Text(line, style: AppType.body));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }
}
