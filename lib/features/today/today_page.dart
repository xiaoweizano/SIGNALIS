// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/clock.dart';
import '../../core/navigation.dart';
import '../../models/app_section.dart';
import '../../models/article.dart';
import '../../models/feed_source.dart';
import '../../state/app_store.dart';
import '../../state/scope.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/panel.dart';
import '../../widgets/radar_orbit.dart';
import '../../widgets/signal_card.dart';
import '../../widgets/stat_tile.dart';
import '../../services/ai/ai_engine.dart';
import '../../core/language_scope.dart';
import '../../core/strings.dart';
import '../../widgets/status_dot.dart';

class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppStore store = SignalisScope.watch(context);
    final List<Article> top = store.topSignals(4);

    return ListView(
      key: const ValueKey<String>('today-page'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        4,
        AppSpacing.page,
        AppSpacing.page,
      ),
      children: <Widget>[
        PageHeader(
          title: AppStrings.ofContext(context).todayTitle,
          subtitle:
              '${formatDate(AppClock.now())} · ${AppStrings.ofContext(context).todaySubtitle}',
          actions: <Widget>[
            OutlinedButton.icon(
              onPressed: () => store.selectSection(AppSection.briefing),
              icon: const Icon(Icons.article_outlined, size: 16),
              label: Text(AppStrings.ofContext(context).viewBriefing),
            ),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            SizedBox(
              width: 210,
              child: StatTile(
                icon: Icons.sensors,
                label: AppStrings.ofContext(context).statSignals,
                value: '${store.articles.length}',
                hint:
                    '${AppStrings.ofContext(context).statSignalsHint} ${store.sources.length}',
              ),
            ),
            SizedBox(
              width: 210,
              child: StatTile(
                icon: Icons.bolt,
                label: AppStrings.ofContext(context).statMomentum,
                value: '${store.highMomentumCount}',
                hint: AppStrings.ofContext(context).statMomentumHint,
              ),
            ),
            SizedBox(
              width: 210,
              child: StatTile(
                icon: Icons.public,
                label: AppStrings.ofContext(context).statOnline,
                value: '${store.onlineSourceCount}/${store.sources.length}',
                hint: AppStrings.ofContext(context).statOnlineHint,
              ),
            ),
            SizedBox(
              width: 210,
              child: StatTile(
                icon: Icons.hub_outlined,
                label: AppStrings.ofContext(context).statFollowed,
                value: '${store.followedRepoCount}',
                hint: 'GitHub Radar',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Widget radar = _RadarPanel(store: store);
            final Widget side = Column(
              children: <Widget>[
                _WatchlistPanel(store: store),
                const SizedBox(height: 16),
                _SourceHealthPanel(store: store),
              ],
            );
            if (constraints.maxWidth >= 1050) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(flex: 3, child: radar),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: side),
                ],
              );
            }
            return Column(
              children: <Widget>[
                radar,
                const SizedBox(height: 16),
                side,
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.section),
        _AiInsightsRow(store: store),
        const SizedBox(height: AppSpacing.section),
        SectionHeader(
          title: AppStrings.ofContext(context).topSignals,
          subtitle: AppStrings.ofContext(context).topSignalsHint,
          trailing: TextButton(
            onPressed: () => store.selectSection(AppSection.discover),
            child: Text(AppStrings.ofContext(context).allSignals),
          ),
        ),
        const SizedBox(height: 12),
        if (top.isEmpty)
          SignalEmptyState(
            icon: Icons.sensors_off,
            title: AppStrings.ofContext(context).noSignals,
            message: AppStrings.ofContext(context).noSignalsHint,
          )
        else
          ...top.map(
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
    );
  }
}

class _RadarPanel extends StatelessWidget {
  const _RadarPanel({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final double progress = store.scanning ? store.scanProgress : 0.78;
    return SignalisPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('SIGNAL FIELD', style: AppType.label),
              const Spacer(),
              Text(
                store.scanning ? 'SCANNING…' : 'STANDBY',
                style: AppType.label.copyWith(
                  color:
                      store.scanning ? AppColors.iceCyan : AppColors.mutedSteel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 340,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: RadarOrbit(
                    progress: progress,
                    signalCount: store.articles.length,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '${store.articles.length}',
                      style: AppType.metric.copyWith(fontSize: 40),
                    ),
                    Text(AppStrings.ofContext(context).activeSignals,
                        style: AppType.label),
                    const SizedBox(height: 6),
                    Text(
                      'DISCOVER · ANALYZE · ANTICIPATE',
                      style: AppType.label.copyWith(
                        fontSize: 8.5,
                        color: AppColors.iceCyan,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const Icon(
                Icons.verified_outlined,
                size: 15,
                color: AppColors.success,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '最近扫描 ${store.lastScanAt == null ? '尚未执行' : formatRelativeTime(store.lastScanAt!)}',
                  style: AppType.meta,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  AppStrings.ofContext(context).radarNote,
                  style: AppType.meta.copyWith(fontSize: 10.5),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WatchlistPanel extends StatelessWidget {
  const _WatchlistPanel({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final List<Article> watched = <Article>[
      ...store.favorites,
      ...store.readLater.where(
        (Article article) => !store.isFavorite(article.id),
      ),
    ].take(4).toList();
    final Map<String, int> tagCounts = <String, int>{};
    for (final Article article in watched) {
      for (final String tag in article.tags) {
        tagCounts.update(tag, (int value) => value + 1, ifAbsent: () => 1);
      }
    }
    final List<String> tags = tagCounts.keys.take(5).toList();

    return SignalisPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: AppStrings.ofContext(context).watchlist,
            subtitle: AppStrings.ofContext(context).watchlistHint,
            trailing: TextButton(
              onPressed: () => store.selectSection(AppSection.library),
              child: Text(AppStrings.ofContext(context).navLibrary),
            ),
          ),
          const SizedBox(height: 12),
          if (watched.isEmpty)
            Text(
              '还没有收藏。打开一个信号并点击书签，关注脉冲会出现在这里。',
              style: AppType.bodyMuted,
            )
          else ...<Widget>[
            for (final Article article in watched)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => openArticle(context, article.id),
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: categoryColorOf(article),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          article.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.body.copyWith(fontSize: 13),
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
            if (tags.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: tags
                    .map(
                      (String tag) => Text(
                        '#$tag',
                        style: AppType.meta.copyWith(
                          color: AppColors.iceCyan,
                        ),
                      ),
                    )
                    .toList(),
              ),
          ],
        ],
      ),
    );
  }

  Color categoryColorOf(Article article) {
    switch (article.category) {
      case SignalCategory.ai:
        return AppColors.signalBlue;
      case SignalCategory.quantum:
        return AppColors.electricViolet;
      case SignalCategory.robotics:
        return AppColors.iceCyan;
      case SignalCategory.space:
        return AppColors.electricViolet;
      case SignalCategory.biotech:
        return AppColors.success;
      case SignalCategory.energy:
        return AppColors.amber;
      case SignalCategory.chips:
        return AppColors.iceCyan;
      case SignalCategory.security:
        return AppColors.amber;
      case SignalCategory.climate:
        return AppColors.success;
      case SignalCategory.other:
        return AppColors.mutedSteel;
    }
  }
}

class _SourceHealthPanel extends StatelessWidget {
  const _SourceHealthPanel({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return SignalisPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: AppStrings.ofContext(context).sourceHealth,
            subtitle: AppStrings.ofContext(context).sourceHealthHint,
            trailing: TextButton(
              onPressed: () => store.selectSection(AppSection.settings),
              child: Text(AppStrings.ofContext(context).manage),
            ),
          ),
          const SizedBox(height: 10),
          for (final FeedSource source in store.sources.take(5))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: <Widget>[
                  StatusDot(health: source.health),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      source.name,
                      style: AppType.body.copyWith(fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${AppStrings.ofContext(context).itemsToday(source.articlesToday)}',
                    style: AppType.meta,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    source.health == SourceHealth.offline
                        ? AppStrings.ofContext(context).needsCheck
                        : AppStrings.ofContext(context).healthy,
                    style: AppType.meta.copyWith(
                      color: sourceHealthColor(source.health),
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

class _AiInsightsRow extends StatelessWidget {
  const _AiInsightsRow({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final List<EventCluster> clusters = store.eventClusters;
    final List<Recommendation> picks = store.recommendations;
    final List<CategoryTrend> trends = store.categoryTrends;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final Widget events = _EventsPanel(clusters: clusters);
        final Widget picksPanel = _RecommendationsPanel(picks: picks);
        final Widget trendPanel = _TrendsPanel(trends: trends);
        if (constraints.maxWidth >= 1200) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(flex: 3, child: events),
              const SizedBox(width: 16),
              Expanded(flex: 3, child: picksPanel),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: trendPanel),
            ],
          );
        }
        return Column(
          children: <Widget>[
            events,
            const SizedBox(height: 16),
            picksPanel,
            const SizedBox(height: 16),
            trendPanel,
          ],
        );
      },
    );
  }
}

class _EventsPanel extends StatelessWidget {
  const _EventsPanel({required this.clusters});

  final List<EventCluster> clusters;

  @override
  Widget build(BuildContext context) {
    return SignalisPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: AppStrings.ofContext(context).events,
            subtitle: AppStrings.ofContext(context).eventsHint,
          ),
          const SizedBox(height: 10),
          if (clusters.isEmpty)
            Text(AppStrings.ofContext(context).eventsEmpty,
                style: AppType.bodyMuted)
          else
            for (final EventCluster cluster in clusters.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      cluster.title,
                      style: AppType.body.copyWith(fontSize: 13.5),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${cluster.category.labelFor(AppLanguageScope.languageOf(context).code)} · ${cluster.articles.length} 条信号 · ${cluster.score.toStringAsFixed(0)} 分',
                      style: AppType.meta,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _RecommendationsPanel extends StatelessWidget {
  const _RecommendationsPanel({required this.picks});

  final List<Recommendation> picks;

  @override
  Widget build(BuildContext context) {
    return SignalisPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: AppStrings.ofContext(context).recommendations,
            subtitle: AppStrings.ofContext(context).recHint,
          ),
          const SizedBox(height: 10),
          if (picks.isEmpty)
            Text(AppStrings.ofContext(context).recEmpty,
                style: AppType.bodyMuted)
          else
            for (final Recommendation pick in picks.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: () => openArticle(context, pick.article.id),
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        pick.article.title,
                        style: AppType.body.copyWith(fontSize: 13.5),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${AppStrings.ofContext(context).matchPercent((pick.score * 100).round())}',
                        style: AppType.meta.copyWith(
                          color: AppColors.iceCyan,
                        ),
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

class _TrendsPanel extends StatelessWidget {
  const _TrendsPanel({required this.trends});

  final List<CategoryTrend> trends;

  @override
  Widget build(BuildContext context) {
    return SignalisPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: AppStrings.ofContext(context).trends,
            subtitle: AppStrings.ofContext(context).trendHint,
          ),
          const SizedBox(height: 10),
          if (trends.isEmpty)
            Text(AppStrings.ofContext(context).trendEmpty,
                style: AppType.bodyMuted)
          else
            for (final CategoryTrend trend in trends.take(4))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        trend.category.labelFor(
                            AppLanguageScope.languageOf(context).code),
                        style: AppType.body.copyWith(fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${trend.recent}',
                      style: AppType.body.copyWith(fontSize: 13),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      trend.momentum > 0
                          ? Icons.trending_up
                          : trend.momentum < 0
                              ? Icons.trending_down
                              : Icons.trending_flat,
                      size: 14,
                      color: trend.momentum > 0
                          ? AppColors.iceCyan
                          : trend.momentum < 0
                              ? AppColors.amber
                              : AppColors.mutedSteel,
                    ),
                    const SizedBox(width: 4),
                    SizedBox(
                      width: 52,
                      child: Text(
                        '${trend.momentum > 0 ? '+' : ''}${(trend.momentum * 100).round()}%',
                        style: AppType.meta,
                        textAlign: TextAlign.right,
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
