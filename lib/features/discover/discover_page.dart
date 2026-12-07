// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/navigation.dart';
import '../../models/article.dart';
import '../../state/app_store.dart';
import '../../state/scope.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/panel.dart';
import '../../widgets/signal_card.dart';

class DiscoverPage extends StatelessWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStore store = SignalisScope.watch(context);
    final List<Article> results = store.filteredArticles;
    final List<SignalCategory> categories = SignalCategory.values
        .where(
          (SignalCategory category) =>
              store.categoryCounts.containsKey(category),
        )
        .toList();

    return CustomScrollView(
      key: const ValueKey<String>('discover-page'),
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            4,
            AppSpacing.page,
            0,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate(<Widget>[
              PageHeader(
                title: '发现',
                subtitle: '从噪声中提取高价值技术信号，按分类、来源与置信度筛选。',
                actions: <Widget>[
                  if (store.query.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => store.setQuery(''),
                      icon: const Icon(Icons.close, size: 16),
                      label: Text('清除 “${store.query}”'),
                    ),
                ],
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    _CategoryFilter(
                      label: '全部',
                      count: store.articles.length,
                      selected: store.category == null,
                      onTap: () => store.selectCategory(null),
                    ),
                    for (final SignalCategory category
                        in categories) ...<Widget>[
                      const SizedBox(width: 8),
                      _CategoryFilter(
                        label: category.label,
                        count: store.categoryCounts[category] ?? 0,
                        selected: store.category == category,
                        onTap: () => store.selectCategory(category),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Text('${results.length} 条信号', style: AppType.section),
                  const SizedBox(width: 10),
                  Text(
                    store.category == null ? '全部领域' : store.category!.label,
                    style: AppType.meta,
                  ),
                  const Spacer(),
                  Text('按发布时间排序', style: AppType.meta),
                ],
              ),
              const SizedBox(height: 14),
            ]),
          ),
        ),
        if (results.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: SignalEmptyState(
              icon: Icons.radar,
              title: '没有匹配的信号',
              message: '调整分类或清除搜索关键词后重试。',
              actionLabel: '清除筛选',
              onAction: () {
                store.setQuery('');
                store.selectCategory(null);
              },
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              0,
              AppSpacing.page,
              AppSpacing.page,
            ),
            sliver: SliverList.builder(
              itemCount: results.length,
              itemBuilder: (BuildContext context, int index) {
                final Article article = results[index];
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
            ),
          ),
      ],
    );
  }
}

class _CategoryFilter extends StatelessWidget {
  const _CategoryFilter({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      label: Text('$label  $count'),
      labelStyle: AppType.meta.copyWith(
        color: selected ? AppColors.iceCyan : AppColors.mutedSteel,
      ),
      backgroundColor: AppColors.deepSpace,
      selectedColor: AppColors.signalBlue.withValues(alpha: 0.16),
      side: BorderSide(
        color: selected
            ? AppColors.iceCyan.withValues(alpha: 0.4)
            : AppColors.panelBorder,
      ),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      showCheckmark: false,
    );
  }
}
