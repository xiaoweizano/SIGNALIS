import '../../core/clock.dart';
import '../../models/article.dart';
import 'ai_provider.dart';

class AiSummary {
  const AiSummary({
    required this.articleId,
    required this.summary,
    required this.provider,
    required this.fromCache,
    this.evidence,
  });

  final String articleId;
  final String summary;
  final String provider;
  final bool fromCache;

  /// Traceability: where the summary came from (title / source / URL).
  final List<AiEvidence>? evidence;
}

/// A citation back to the underlying article so AI output is verifiable.
class AiEvidence {
  const AiEvidence({
    required this.articleId,
    required this.title,
    required this.sourceName,
    required this.url,
    required this.publishedAt,
  });

  final String articleId;
  final String title;
  final String sourceName;
  final String url;
  final DateTime publishedAt;
}

class EventCluster {
  const EventCluster({
    required this.title,
    required this.category,
    required this.articles,
    required this.score,
  });

  final String title;
  final SignalCategory category;
  final List<Article> articles;

  /// Combined confidence × recency × breadth.
  final double score;
}

class TrendPoint {
  const TrendPoint({
    required this.day,
    required this.count,
  });

  final String day;
  final int count;
}

class CategoryTrend {
  const CategoryTrend({
    required this.category,
    required this.recent,
    required this.previous,
    required this.points,
  });

  final SignalCategory category;
  final int recent;
  final int previous;
  final List<TrendPoint> points;

  /// Relative change, -1.0 .. +N (previous == 0 → 1.0 when recent > 0).
  double get momentum {
    if (previous == 0) {
      return recent > 0 ? 1.0 : 0.0;
    }
    return (recent - previous) / previous;
  }
}

class Recommendation {
  const Recommendation({
    required this.article,
    required this.reason,
    required this.score,
  });

  final Article article;
  final String reason;
  final double score;
}

/// AI layer: summaries, event clustering, trend analysis and personalised
/// recommendations. Every method has a deterministic local fallback so the
/// product works without an API key.
class AiEngine {
  AiEngine({
    AiProvider? provider,
    DateTime Function()? clock,
  })  : provider = provider ?? const ExtractiveAiProvider(),
        _clock = clock ?? AppClock.now;

  final AiProvider provider;
  final DateTime Function() _clock;
  final Map<String, AiSummary> _summaries = <String, AiSummary>{};

  // ---- Cost and frequency control -----------------------------------------
  /// Hard caps so a misconfigured key cannot burn through quota unnoticed.
  static const int dailyCallLimit = 300;
  static const Duration minCallInterval = Duration(seconds: 2);

  int _callsToday = 0;
  String? _callDay;
  DateTime? _lastCallAt;
  int _skippedForBudget = 0;

  /// Number of provider calls skipped because a limit was hit.
  int get skippedForBudget => _skippedForBudget;

  int get callsToday => _callsToday;

  bool get canCallProvider {
    final DateTime now = _clock();
    final String day = '${now.year}-${now.month}-${now.day}';
    if (_callDay != day) {
      _callDay = day;
      _callsToday = 0;
    }
    if (_callsToday >= dailyCallLimit) {
      return false;
    }
    final DateTime? last = _lastCallAt;
    if (last != null && now.difference(last) < minCallInterval) {
      return false;
    }
    return true;
  }

  void _noteCall() {
    final DateTime now = _clock();
    _callsToday++;
    _lastCallAt = now;
  }

  static const String summaryPrompt =
      '你是 SIGNALIS 的技术情报分析员。用 2-3 句中文概括这条信号的核心事实、'
      '为什么重要、以及需要留意的风险或不确定性。只依据给定内容，不要编造。';

  Future<AiSummary> summarize(Article article, {bool force = false}) async {
    final AiSummary? cached = _summaries[article.id];
    if (cached != null && !force) {
      return AiSummary(
        articleId: cached.articleId,
        summary: cached.summary,
        provider: cached.provider,
        fromCache: true,
        evidence: cached.evidence,
      );
    }
    final String body = '标题：${article.title}\n来源：${article.sourceName}\n'
        '领域：${article.category.label}\n摘要：${article.summary}\n正文节选：'
        '${_clip(article.content, 1600)}';
    final AiEvidence evidence = AiEvidence(
      articleId: article.id,
      title: article.title,
      sourceName: article.sourceName,
      url: article.url,
      publishedAt: article.publishedAt,
    );
    final bool usePaid = provider.info.requiresKey;
    String summary;
    String usedProvider;
    if (usePaid && !canCallProvider) {
      // Budget or minimum interval exceeded: degrade to the local extractive
      // digest instead of spending another provider call.
      _skippedForBudget++;
      summary = await const ExtractiveAiProvider().complete(
        systemPrompt: summaryPrompt,
        userPrompt: body,
      );
      usedProvider = '本地抽取式（预算保护）';
    } else {
      if (usePaid) {
        _noteCall();
      }
      summary = await provider.complete(
        systemPrompt: summaryPrompt,
        userPrompt: body,
        temperature: 0.2,
      );
      usedProvider = provider.info.name;
    }
    final AiSummary result = AiSummary(
      articleId: article.id,
      summary: summary.trim(),
      provider: usedProvider,
      fromCache: false,
      evidence: <AiEvidence>[evidence],
    );
    _summaries[article.id] = result;
    return result;
  }

  /// Groups near-duplicate signals into events using category + title token
  /// overlap, ranked by breadth and confidence.
  List<EventCluster> clusterEvents(List<Article> articles, {int limit = 5}) {
    final List<List<Article>> groups = <List<Article>>[];
    for (final Article article in articles) {
      final List<String> tokens = _tokens(article.title);
      List<Article>? target;
      for (final List<Article> group in groups) {
        final Article representative = group.first;
        if (representative.category != article.category) {
          continue;
        }
        final double overlap = _jaccard(tokens, _tokens(representative.title));
        if (overlap >= 0.18) {
          target = group;
          break;
        }
      }
      if (target != null) {
        target.add(article);
      } else {
        groups.add(<Article>[article]);
      }
    }
    final List<EventCluster> clusters = groups
        .map((List<Article> group) {
          final Article lead = (List<Article>.of(group)
                ..sort((Article a, Article b) =>
                    b.confidence.compareTo(a.confidence)))
              .first;
          final double confidence = lead.confidence;
          final double breadth = (group.length / 6).clamp(0, 1);
          return EventCluster(
            title: lead.title,
            category: lead.category,
            articles: List<Article>.unmodifiable(group),
            score: (confidence * 0.7 + breadth * 0.3) * 100,
          );
        })
        .where((EventCluster cluster) => cluster.articles.length >= 2)
        .toList()
      ..sort((EventCluster a, EventCluster b) => b.score.compareTo(a.score));
    if (clusters.isEmpty) {
      // No strict clusters: return most-recent articles as single events.
      final List<Article> recent = List<Article>.of(articles)
        ..sort(
            (Article a, Article b) => b.publishedAt.compareTo(a.publishedAt));
      final List<EventCluster> all = recent.take(limit).map((Article lead) {
        return EventCluster(
          title: lead.title,
          category: lead.category,
          articles: <Article>[lead],
          score: lead.confidence * 100,
        );
      }).toList();
      return all;
    }
    return clusters.take(limit).toList();
  }

  /// 7-day trend per category: recent window vs previous window.
  List<CategoryTrend> analyzeTrends(
    List<Article> articles, {
    int windowDays = 7,
  }) {
    final DateTime now = _clock();
    final Map<SignalCategory, List<Article>> byCategory =
        <SignalCategory, List<Article>>{};
    for (final Article article in articles) {
      byCategory.putIfAbsent(article.category, () => <Article>[]).add(article);
    }
    final List<CategoryTrend> trends = <CategoryTrend>[];
    for (final MapEntry<SignalCategory, List<Article>> entry
        in byCategory.entries) {
      final List<TrendPoint> points = <TrendPoint>[];
      int recent = 0;
      int previous = 0;
      for (int back = windowDays - 1; back >= 0; back--) {
        final DateTime day = now.subtract(Duration(days: back));
        final int count = entry.value.where((Article a) {
          return a.publishedAt.year == day.year &&
              a.publishedAt.month == day.month &&
              a.publishedAt.day == day.day;
        }).length;
        recent += count;
        points.add(TrendPoint(day: _day(day), count: count));
      }
      previous = entry.value.where((Article a) {
        final int diff = now.difference(a.publishedAt).inDays;
        return diff >= windowDays && diff < windowDays * 2;
      }).length;
      trends.add(
        CategoryTrend(
          category: entry.key,
          recent: recent,
          previous: previous,
          points: points,
        ),
      );
    }
    trends.sort((CategoryTrend a, CategoryTrend b) {
      final int byMomentum = b.momentum.compareTo(a.momentum);
      return byMomentum != 0 ? byMomentum : b.recent.compareTo(a.recent);
    });
    return trends;
  }

  /// Personalised picks: category affinity from read/favourite history,
  /// recency decay, excluding already-read articles.
  List<Recommendation> recommend(
    List<Article> articles, {
    required Set<String> readIds,
    required Set<String> favoriteIds,
    int limit = 5,
  }) {
    final Map<SignalCategory, double> affinity = <SignalCategory, double>{};
    for (final Article article in articles) {
      double weight = 0;
      if (favoriteIds.contains(article.id)) {
        weight += 2.0;
      }
      if (readIds.contains(article.id)) {
        weight += 1.0;
      }
      if (weight > 0) {
        affinity.update(
          article.category,
          (double value) => value + weight,
          ifAbsent: () => weight,
        );
      }
    }
    final DateTime now = _clock();
    final List<Recommendation> picks = <Recommendation>[];
    for (final Article article in articles) {
      if (readIds.contains(article.id) || favoriteIds.contains(article.id)) {
        continue;
      }
      final double categoryScore = affinity[article.category] ?? 0;
      final int ageHours = now.difference(article.publishedAt).inHours;
      final double recency = (1 / (1 + ageHours / 48)).clamp(0, 1);
      final double score =
          categoryScore * 0.5 + article.confidence * 0.35 + recency * 0.15;
      final String reason =
          categoryScore > 0 ? '你关注 ${article.category.label} 领域' : '高置信度信号';
      picks.add(
        Recommendation(article: article, reason: reason, score: score),
      );
    }
    picks.sort(
      (Recommendation a, Recommendation b) => b.score.compareTo(a.score),
    );
    return picks.take(limit).toList();
  }

  List<String> _tokens(String title) {
    final String lower = title.toLowerCase();
    final Set<String> tokens = <String>{};
    String previous = '';
    for (final String char in lower.split('')) {
      if (RegExp(r'[一-鿿]').hasMatch(char)) {
        tokens.add(char);
        if (previous.isNotEmpty) {
          tokens.add('$previous$char');
        }
        previous = char;
      } else {
        previous = '';
      }
    }
    for (final String word in lower
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
        .split(' ')) {
      if (word.length >= 3) {
        tokens.add(word);
      }
    }
    return tokens.toList();
  }

  double _jaccard(List<String> a, List<String> b) {
    final Set<String> left = a.toSet();
    final Set<String> right = b.toSet();
    if (left.isEmpty || right.isEmpty) {
      return 0;
    }
    return left.intersection(right).length / left.union(right).length;
  }

  String _clip(String value, int max) =>
      value.length <= max ? value : value.substring(0, max);

  String _day(DateTime time) =>
      '${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';
}
