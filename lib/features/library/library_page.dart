// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/strings.dart';

import '../../core/formatters.dart';
import '../../core/navigation.dart';
import '../article/reading_tracker.dart';
import '../../models/article.dart';
import '../../services/library/library_service.dart';
import '../../state/app_store.dart';
import '../../state/scope.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/panel.dart';
import '../../widgets/signal_card.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final TextEditingController _newTopic = TextEditingController();

  @override
  void dispose() {
    _newTopic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = SignalisScope.watch(context);
    return DefaultTabController(
      length: 5,
      child: Column(
        key: const ValueKey<String>('library-page'),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              4,
              AppSpacing.page,
              0,
            ),
            child: PageHeader(
              title: AppStrings.ofContext(context).libraryTitle,
              subtitle: AppStrings.ofContext(context).librarySubtitle,
              actions: <Widget>[
                OutlinedButton.icon(
                  onPressed: () => _export(context, store),
                  icon: const Icon(Icons.download_outlined, size: 16),
                  label: Text(AppStrings.ofContext(context).exportBackup),
                ),
                OutlinedButton.icon(
                  onPressed: () => _import(context, store),
                  icon: const Icon(Icons.upload_outlined, size: 16),
                  label: Text(AppStrings.ofContext(context).importBackup),
                ),
              ],
            ),
          ),
          const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: AppColors.silver,
            unselectedLabelColor: AppColors.mutedSteel,
            indicatorColor: AppColors.signalBlue,
            dividerColor: AppColors.panelBorder,
            tabs: <Widget>[
              Tab(text: '收藏'),
              Tab(text: '稍后读'),
              Tab(text: '标签'),
              Tab(text: '专题'),
              Tab(text: '历史'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: <Widget>[
                _ArticleList(
                  store: store,
                  articles: store.favorites,
                  emptyTitle: '还没有收藏',
                  emptyMessage: '在信号卡片或阅读页点击书签，收藏会出现在这里。',
                ),
                _ArticleList(
                  store: store,
                  articles: store.readLater,
                  emptyTitle: '稍后读为空',
                  emptyMessage: '把暂时没时间读的信号加入稍后读，稍后集中处理。',
                ),
                _TagsTab(store: store),
                _TopicsTab(
                  store: store,
                  controller: _newTopic,
                ),
                _HistoryTab(store: store),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _export(BuildContext context, AppStore store) async {
  final String path = await store.exportLibrary();
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已导出：$path'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

Future<void> _import(BuildContext context, AppStore store) async {
  final TextEditingController path = TextEditingController();
  final TextEditingController content = TextEditingController();
  String? error;
  final bool? done = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) => AlertDialog(
        backgroundColor: AppColors.deepSpace,
        title: Text('导入备份', style: AppType.section),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: path,
                      style: AppType.body.copyWith(fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: '备份文件路径',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () async {
                      final File file = File(path.text.trim());
                      if (!await file.exists()) {
                        setState(() => error = '文件不存在');
                        return;
                      }
                      content.text = await file.readAsString();
                      setState(() => error = null);
                    },
                    child: const Text('读取'),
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
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              final bool ok = await store.importLibrary(content.text);
              if (!ok) {
                setState(() => error = '不是有效的 SIGNALIS 备份');
                return;
              }
              if (context.mounted) {
                Navigator.of(context).pop(true);
              }
            },
            child: const Text('导入'),
          ),
        ],
      ),
    ),
  );
  path.dispose();
  content.dispose();
  if (done == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('资料库已导入'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _ArticleList extends StatelessWidget {
  const _ArticleList({
    required this.store,
    required this.articles,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final AppStore store;
  final List<Article> articles;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (articles.isEmpty) {
      return SignalEmptyState(
        icon: Icons.bookmarks_outlined,
        title: emptyTitle,
        message: emptyMessage,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        20,
        AppSpacing.page,
        AppSpacing.page,
      ),
      itemCount: articles.length,
      itemBuilder: (BuildContext context, int index) {
        final Article article = articles[index];
        return SignalCard(
          article: article,
          isFavorite: store.isFavorite(article.id),
          isReadLater: store.isReadLater(article.id),
          isRead: store.isRead(article.id),
          onTap: () => openArticle(context, article.id),
          onFavorite: () => store.toggleFavorite(article.id),
          onReadLater: () => store.toggleReadLater(article.id),
        );
      },
    );
  }
}

class _TagsTab extends StatefulWidget {
  const _TagsTab({required this.store});

  final AppStore store;

  @override
  State<_TagsTab> createState() => _TagsTabState();
}

class _TagsTabState extends State<_TagsTab> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = widget.store;
    final Set<String> tags = store.allTags;
    final List<Article> filtered = store.tagFiltered;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        20,
        AppSpacing.page,
        AppSpacing.page,
      ),
      children: <Widget>[
        SignalisPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SectionHeader(
                title: '标签',
                subtitle: '点击标签筛选（AND），可在阅读页为信号添加标签',
              ),
              const SizedBox(height: 12),
              if (tags.isEmpty)
                Text('还没有标签。打开任意信号，在标签栏添加。', style: AppType.bodyMuted)
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: tags
                      .map(
                        (String tag) => FilterChip(
                          selected: store.activeTags.contains(tag),
                          label: Text('#$tag'),
                          onSelected: (_) => store.toggleTagFilter(tag),
                          backgroundColor: AppColors.deepSpace,
                          selectedColor:
                              AppColors.signalBlue.withValues(alpha: 0.18),
                          side: const BorderSide(color: AppColors.panelBorder),
                          showCheckmark: false,
                          labelStyle: AppType.meta.copyWith(
                            color: store.activeTags.contains(tag)
                                ? AppColors.iceCyan
                                : AppColors.mutedSteel,
                          ),
                        ),
                      )
                      .toList(),
                ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: AppType.body.copyWith(fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: '为哪条信号加标签？（输入标题关键词）',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.tonal(
                    onPressed: () => _showPicker(context, store),
                    child: const Text('选择信号'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (store.activeTags.isNotEmpty) ...<Widget>[
          Text(
            '筛选结果：${filtered.length} 条',
            style: AppType.section,
          ),
          const SizedBox(height: 10),
          ...filtered.take(20).map(
                (Article article) => SignalCard(
                  article: article,
                  isFavorite: store.isFavorite(article.id),
                  isReadLater: store.isReadLater(article.id),
                  isRead: store.isRead(article.id),
                  onTap: () => openArticle(context, article.id),
                  onFavorite: () => store.toggleFavorite(article.id),
                  onReadLater: () => store.toggleReadLater(article.id),
                ),
              ),
        ],
      ],
    );
  }

  void _showPicker(BuildContext context, AppStore store) {
    final String query = _controller.text.trim().toLowerCase();
    final List<Article> matches = store.articles
        .where((Article article) =>
            query.isEmpty || article.title.toLowerCase().contains(query))
        .take(12)
        .toList();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.deepSpace,
      isScrollControlled: true,
      builder: (BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('选择信号添加标签', style: AppType.section),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: matches.length,
                  itemBuilder: (BuildContext context, int index) {
                    final Article article = matches[index];
                    return ListTile(
                      dense: true,
                      title: Text(
                        article.title,
                        style: AppType.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${article.sourceName} · 标签：${store.tagsFor(article.id).join('、')}',
                        style: AppType.meta,
                      ),
                      trailing: const Icon(Icons.add, size: 18),
                      onTap: () async {
                        Navigator.of(context).pop();
                        await _askTag(context, store, article);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _askTag(
    BuildContext context,
    AppStore store,
    Article article,
  ) async {
    final TextEditingController controller = TextEditingController();
    final String? tag = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        backgroundColor: AppColors.deepSpace,
        title: Text('添加标签', style: AppType.section),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: AppType.body,
          decoration: const InputDecoration(
            labelText: '标签名称',
            border: OutlineInputBorder(),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('添加'),
          ),
        ],
      ),
    );
    if (tag != null && tag.isNotEmpty) {
      store.addTag(article.id, tag);
    }
  }
}

class _TopicsTab extends StatelessWidget {
  const _TopicsTab({required this.store, required this.controller});

  final AppStore store;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final List<Topic> topics = store.topics;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        20,
        AppSpacing.page,
        AppSpacing.page,
      ),
      children: <Widget>[
        SignalisPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const SectionHeader(
                title: '专题',
                subtitle: '把相关信号组织成可跟踪的专题',
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: controller,
                      style: AppType.body.copyWith(fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: '专题名称，例如：端侧 AI / 量子纠错',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.tonal(
                    onPressed: () {
                      final String name = controller.text.trim();
                      if (name.isEmpty) {
                        return;
                      }
                      store.createTopic(name, <String>[]);
                      controller.clear();
                    },
                    child: const Text('创建专题'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (topics.isEmpty)
          const SignalEmptyState(
            icon: Icons.topic_outlined,
            title: '还没有专题',
            message: '创建一个专题，然后在阅读页把信号加入专题。',
          )
        else
          for (final Topic topic in topics)
            SignalisPanel(
              margin: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(topic.name, style: AppType.section),
                      ),
                      Text(
                        '${topic.articleIds.length} 条信号',
                        style: AppType.meta,
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: '删除专题',
                        onPressed: () => store.removeTopic(topic.id),
                        icon: const Icon(Icons.delete_outline, size: 17),
                        color: AppColors.mutedSteel,
                      ),
                    ],
                  ),
                  if (topic.articleIds.isEmpty)
                    Text('暂无信号。', style: AppType.meta)
                  else
                    for (final String id in topic.articleIds.take(5))
                      if (store.articleById(id) != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: InkWell(
                            onTap: () => openArticle(context, id),
                            child: Text(
                              store.articleById(id)!.title,
                              style: AppType.body.copyWith(fontSize: 13),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                ],
              ),
            ),
      ],
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final List<ReadingRecord> records = store.readingRecords;
    if (records.isEmpty) {
      return const SignalEmptyState(
        icon: Icons.history,
        title: '还没有阅读记录',
        message: '打开过的信号会记录在这里，包含打开次数与最近阅读时间。',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        20,
        AppSpacing.page,
        AppSpacing.page,
      ),
      children: <Widget>[
        SignalisPanel(
          child: Column(
            children: <Widget>[
              SectionHeader(
                title: '阅读记录',
                subtitle: '${records.length} 条 · 最近打开优先',
                trailing: TextButton(
                  onPressed: store.library.clearHistory,
                  child: const Text('清空'),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ReadingStatChip(
                    icon: Icons.today_outlined,
                    label: '今日 ${formatDuration(store.readSecondsToday())}',
                  ),
                  ReadingStatChip(
                    icon: Icons.timelapse,
                    label: '累计 ${formatDuration(store.totalReadSeconds)}',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final ReadingRecord record in records.take(30))
                InkWell(
                  onTap: () => openArticle(context, record.articleId),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                record.title.isEmpty
                                    ? record.articleId
                                    : record.title,
                                style: AppType.body.copyWith(fontSize: 13.5),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${record.sourceName.isEmpty ? '—' : record.sourceName}'
                                ' · 打开 ${record.openCount} 次'
                                '${record.readSeconds > 0 ? ' · 阅读 ${formatDuration(record.readSeconds)}' : ''}'
                                '${record.completion > 0 ? ' · 完成 ${(record.completion * 100).round()}%' : ''}'
                                ' · ${formatRelativeTime(record.lastOpenedAt)}',
                                style: AppType.meta,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: AppColors.mutedSteel,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
