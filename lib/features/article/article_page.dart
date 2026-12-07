// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/strings.dart';

import '../../core/formatters.dart';
import '../../models/article.dart';
import '../../models/feed_source.dart';
import '../../services/ai/ai_engine.dart';
import '../../services/library/library_service.dart';
import '../../services/translate/translation_engine.dart';
import '../../state/app_store.dart';
import '../../state/scope.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/brand_background.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/category_badge.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/panel.dart';
import '../../widgets/status_dot.dart';
import 'reading_tracker.dart';

class ArticlePage extends StatelessWidget {
  const ArticlePage({super.key, required this.articleId});

  final String articleId;

  @override
  Widget build(BuildContext context) {
    final AppStore store = SignalisScope.watch(context);
    final Article? article = store.articleById(articleId);
    if (article == null) {
      return Scaffold(
        body: BrandBackground(
          child: SignalEmptyState(
            icon: Icons.article_outlined,
            title: AppStrings.ofContext(context).articleMissing,
            message: AppStrings.ofContext(context).articleMissingHint,
          ),
        ),
      );
    }
    final FeedSource? source = store.sourceById(article.sourceId);
    final List<Article> related = store.relatedArticles(article);

    return Scaffold(
      backgroundColor: AppColors.voidBlue,
      body: BrandBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              _ArticleTopBar(store: store, article: article),
              Expanded(
                child: ReadingTracker(
                  onReport: (int seconds, double completion) =>
                      store.recordReading(
                    article.id,
                    readSeconds: seconds,
                    completion: completion,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      8,
                      AppSpacing.page,
                      40,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1160),
                        child: LayoutBuilder(
                          builder: (
                            BuildContext context,
                            BoxConstraints constraints,
                          ) {
                            final Widget content = _ArticleBody(
                              store: store,
                              article: article,
                            );
                            final Widget sidebar = _ArticleSidebar(
                              store: store,
                              article: article,
                              source: source,
                              related: related,
                            );
                            if (constraints.maxWidth >= 980) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Expanded(flex: 3, child: content),
                                  const SizedBox(width: 24),
                                  SizedBox(width: 300, child: sidebar),
                                ],
                              );
                            }
                            return Column(
                              children: <Widget>[
                                content,
                                const SizedBox(height: 24),
                                sidebar,
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArticleTopBar extends StatelessWidget {
  const _ArticleTopBar({required this.store, required this.article});

  final AppStore store;
  final Article article;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: 12,
      ),
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: AppStrings.ofContext(context).back,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back, size: 20),
            color: AppColors.silver,
          ),
          const SizedBox(width: 4),
          const BrandLogo(size: 28, showWordmark: true),
          const Spacer(),
          IconButton(
            tooltip: store.isFavorite(article.id)
                ? AppStrings.ofContext(context).unfavorite
                : AppStrings.ofContext(context).favorite,
            onPressed: () => store.toggleFavorite(article.id),
            icon: Icon(
              store.isFavorite(article.id)
                  ? Icons.bookmark
                  : Icons.bookmark_border,
              size: 20,
            ),
            color: store.isFavorite(article.id)
                ? AppColors.iceCyan
                : AppColors.mutedSteel,
          ),
          IconButton(
            tooltip: store.isReadLater(article.id)
                ? AppStrings.ofContext(context).removeReadLater
                : AppStrings.ofContext(context).readLater,
            onPressed: () => store.toggleReadLater(article.id),
            icon: Icon(
              store.isReadLater(article.id)
                  ? Icons.schedule
                  : Icons.schedule_outlined,
              size: 20,
            ),
            color: store.isReadLater(article.id)
                ? AppColors.iceCyan
                : AppColors.mutedSteel,
          ),
        ],
      ),
    );
  }
}

class _ArticleBody extends StatelessWidget {
  const _ArticleBody({required this.store, required this.article});

  final AppStore store;
  final Article article;

  @override
  Widget build(BuildContext context) {
    final List<String> paragraphs = article.content
        .split('\n\n')
        .where((String paragraph) => paragraph.trim().isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            SignalCategoryBadge(category: article.category),
            const SizedBox(width: 10),
            Text(
              '${article.sourceName} · ${formatRelativeTime(article.publishedAt)} · ${AppStrings.ofContext(context).readMinutes(article.readingMinutes)}',
              style: AppType.meta,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          article.title,
          style: AppType.display.copyWith(fontSize: 32, height: 1.35),
        ),
        const SizedBox(height: 12),
        Text(
          '${article.author.isEmpty ? article.sourceName : article.author} · 置信度 ${(article.confidence * 100).round()}% · 动量 ${article.momentum >= 0 ? '+' : ''}${(article.momentum * 100).round()}%',
          style: AppType.meta,
        ),
        const SizedBox(height: 20),
        SignalisPanel(
          padding: const EdgeInsets.all(20),
          color: AppColors.deepSpace,
          child: Text(
            article.summary.isEmpty
                ? AppStrings.ofContext(context).noSummary
                : article.summary,
            style: AppType.body.copyWith(
              fontSize: 15,
              height: 1.8,
              color: AppColors.silver,
            ),
          ),
        ),
        const SizedBox(height: 24),
        for (final String paragraph in paragraphs) ...<Widget>[
          Text(
            paragraph.trim(),
            style: AppType.body.copyWith(
              fontSize: 15,
              height: 1.95,
              color: AppColors.silver.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 18),
        ],
        if (store.aiSummaryFor(article.id) != null) ...<Widget>[
          const SizedBox(height: 8),
          _AiSummaryBlock(summary: store.aiSummaryFor(article.id)!),
        ],
        if (store.translationFor(article.id) != null) ...<Widget>[
          const SizedBox(height: 8),
          _BilingualBlock(
            document: store.translationFor(article.id)!,
            translating: store.isTranslating(article.id),
            onRetry: () => store.translateArticle(article.id),
          ),
        ],
        _TagEditor(store: store, article: article),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: () => store.toggleFavorite(article.id),
              icon: Icon(
                store.isFavorite(article.id)
                    ? Icons.bookmark
                    : Icons.bookmark_border,
                size: 16,
              ),
              label: Text(
                store.isFavorite(article.id) ? '已收藏' : '收藏',
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => store.toggleReadLater(article.id),
              icon: Icon(
                store.isReadLater(article.id)
                    ? Icons.schedule
                    : Icons.schedule_outlined,
                size: 16,
              ),
              label: Text(
                store.isReadLater(article.id) ? '已加入稍后读' : '稍后读',
              ),
            ),
            _TranslateButton(store: store, article: article),
            _SummarizeButton(store: store, article: article),
            _TopicButton(store: store, article: article),
          ],
        ),
      ],
    );
  }
}

class _ArticleSidebar extends StatelessWidget {
  const _ArticleSidebar({
    required this.store,
    required this.article,
    required this.source,
    required this.related,
  });

  final AppStore store;
  final Article article;
  final FeedSource? source;
  final List<Article> related;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SignalisPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(AppStrings.ofContext(context).source, style: AppType.label),
              const SizedBox(height: 10),
              if (source == null)
                Text(article.sourceName, style: AppType.section)
              else ...<Widget>[
                Text(source!.name, style: AppType.section),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    StatusDot(health: source!.health, showLabel: true),
                    const SizedBox(width: 10),
                    Text(
                      source!.lastFetchedAt == null
                          ? '尚未同步'
                          : '同步于 ${formatRelativeTime(source!.lastFetchedAt!)}',
                      style: AppType.meta,
                    ),
                  ],
                ),
                if (source!.error != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    source!.error!,
                    style: AppType.meta.copyWith(color: AppColors.amber),
                  ),
                ],
              ],
              const SizedBox(height: 12),
              Text('语言 ${article.language.toUpperCase()}', style: AppType.meta),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SignalisPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('相关信号', style: AppType.label),
              const SizedBox(height: 10),
              if (related.isEmpty)
                Text(AppStrings.ofContext(context).noRelated,
                    style: AppType.meta)
              else
                for (final Article item in related)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) =>
                              ArticlePage(articleId: item.id),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            item.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.body.copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.category.label,
                            style: AppType.meta,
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

class _TranslateButton extends StatelessWidget {
  const _TranslateButton({required this.store, required this.article});

  final AppStore store;
  final Article article;

  @override
  Widget build(BuildContext context) {
    final BilingualDocument? document = store.translationFor(article.id);
    final bool busy = store.isTranslating(article.id);
    final String target = store.translationSettings.targetLanguage;
    return OutlinedButton.icon(
      onPressed: busy
          ? null
          : () async {
              final BilingualDocument result =
                  await store.translateArticle(article.id);
              if (result.missingKey && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(result.error ?? '翻译未配置'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
      icon: Icon(
        busy
            ? Icons.hourglass_top
            : (document == null ? Icons.translate : Icons.translate),
        size: 16,
      ),
      label: Text(
        busy
            ? '翻译中…'
            : document == null
                ? '双语阅读（→ ${target.toUpperCase()}）'
                : '重新翻译',
      ),
    );
  }
}

class _BilingualBlock extends StatelessWidget {
  const _BilingualBlock({
    required this.document,
    required this.translating,
    required this.onRetry,
  });

  final BilingualDocument document;
  final bool translating;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return SignalisPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.translate, size: 17, color: AppColors.iceCyan),
              const SizedBox(width: 8),
              Text(
                '${document.sourceLanguage.toUpperCase()} → ${document.targetLanguage.toUpperCase()}',
                style: AppType.label.copyWith(color: AppColors.iceCyan),
              ),
              const Spacer(),
              if (translating)
                Text('处理中…', style: AppType.meta)
              else
                Text(
                  '${(document.progress * 100).round()}% · 缓存 ${document.fromCache}',
                  style: AppType.meta,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (document.missingKey || document.error != null) ...<Widget>[
            Text(
              document.error ?? '翻译失败',
              style: AppType.meta.copyWith(color: AppColors.amber),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => onRetry(),
              child: const Text('重试'),
            ),
          ] else
            for (final BilingualSegment segment
                in document.segments) ...<Widget>[
              Text(
                segment.original,
                style: AppType.bodyMuted.copyWith(fontSize: 13.5),
              ),
              const SizedBox(height: 4),
              Text(
                segment.translated.isEmpty ? '（未翻译）' : segment.translated,
                style: AppType.body.copyWith(fontSize: 15, height: 1.8),
              ),
              const SizedBox(height: 14),
            ],
        ],
      ),
    );
  }
}

class _SummarizeButton extends StatelessWidget {
  const _SummarizeButton({required this.store, required this.article});

  final AppStore store;
  final Article article;

  @override
  Widget build(BuildContext context) {
    final bool busy = store.isSummarizing(article.id);
    return OutlinedButton.icon(
      onPressed: busy
          ? null
          : () async {
              await store.summarizeArticle(article.id);
            },
      icon: Icon(
        busy ? Icons.hourglass_top : Icons.auto_awesome,
        size: 16,
      ),
      label: Text(busy ? '摘要生成中…' : 'AI 摘要'),
    );
  }
}

class _AiSummaryBlock extends StatelessWidget {
  const _AiSummaryBlock({required this.summary});

  final AiSummary summary;

  @override
  Widget build(BuildContext context) {
    return SignalisPanel(
      padding: const EdgeInsets.all(18),
      color: AppColors.deepSpace,
      borderColor: AppColors.electricViolet.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.auto_awesome,
                size: 16,
                color: AppColors.electricViolet,
              ),
              const SizedBox(width: 8),
              Text(
                'AI 摘要',
                style: AppType.label.copyWith(color: AppColors.electricViolet),
              ),
              const Spacer(),
              Text(
                '${summary.provider}${summary.fromCache ? ' · 缓存' : ''}',
                style: AppType.meta,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            summary.summary,
            style: AppType.body.copyWith(fontSize: 14.5, height: 1.8),
          ),
        ],
      ),
    );
  }
}

class _TagEditor extends StatefulWidget {
  const _TagEditor({required this.store, required this.article});

  final AppStore store;
  final Article article;

  @override
  State<_TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends State<_TagEditor> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Set<String> tags = <String>{
      ...widget.article.tags,
      ...widget.store.tagsFor(widget.article.id),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (tags.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: tags
                .map(
                  (String tag) => InputChip(
                    label: Text('#$tag'),
                    onDeleted: widget.store
                            .tagsFor(widget.article.id)
                            .contains(tag)
                        ? () => widget.store.removeTag(widget.article.id, tag)
                        : null,
                    deleteIcon: const Icon(Icons.close, size: 13),
                    backgroundColor: AppColors.deepSpace,
                    side: const BorderSide(color: AppColors.panelBorder),
                    labelStyle:
                        AppType.meta.copyWith(color: AppColors.signalBlue),
                  ),
                )
                .toList(),
          ),
        const SizedBox(height: 10),
        SizedBox(
          width: 280,
          child: TextField(
            controller: _controller,
            style: AppType.body.copyWith(fontSize: 13),
            onSubmitted: (String value) {
              final String tag = value.trim();
              if (tag.isNotEmpty) {
                widget.store.addTag(widget.article.id, tag);
                _controller.clear();
              }
            },
            decoration: const InputDecoration(
              labelText: '添加标签后回车',
              isDense: true,
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.local_offer_outlined, size: 16),
            ),
          ),
        ),
      ],
    );
  }
}

class _TopicButton extends StatelessWidget {
  const _TopicButton({required this.store, required this.article});

  final AppStore store;
  final Article article;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => _open(context),
      icon: const Icon(Icons.topic_outlined, size: 16),
      label: Text(AppStrings.ofContext(context).addToTopic),
    );
  }

  void _open(BuildContext context) {
    final TextEditingController controller = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.deepSpace,
      builder: (BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('加入专题', style: AppType.section),
              const SizedBox(height: 12),
              if (store.topics.isEmpty)
                Text('还没有专题，先在资料库中创建一个。', style: AppType.bodyMuted)
              else
                for (final Topic topic in store.topics)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(topic.name, style: AppType.body),
                    subtitle: Text(
                      '${topic.articleIds.length} 条信号',
                      style: AppType.meta,
                    ),
                    onTap: () {
                      store.library.addToTopic(topic.id, article.id);
                      Navigator.of(context).pop();
                    },
                  ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: controller,
                      style: AppType.body.copyWith(fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: '新建专题并加入',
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
                      store.createTopic(name, <String>[article.id]);
                      Navigator.of(context).pop();
                    },
                    child: const Text('创建'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
