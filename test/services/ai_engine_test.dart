import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/services/ai/ai_engine.dart';
import 'package:signalis/services/ai/ai_provider.dart';

Article _article({
  required String id,
  required String title,
  SignalCategory category = SignalCategory.ai,
  double confidence = 0.8,
  DateTime? date,
  String summary = '',
}) {
  return Article(
    id: id,
    sourceId: 'src',
    sourceName: 'Source',
    title: title,
    summary: summary.isEmpty ? '$title 的摘要内容。' : summary,
    content: '$title 的正文内容。',
    author: 'A',
    publishedAt: date ?? DateTime(2026, 12, 5, 9),
    category: category,
    tags: const <String>[],
    confidence: confidence,
    momentum: 0,
    language: 'zh',
  );
}

void main() {
  group('AiEngine.summarize', () {
    test('uses extractive provider and caches', () async {
      final AiEngine engine = AiEngine(clock: () => DateTime(2026, 12, 5));
      final Article article = _article(id: 'a1', title: '端侧多模态推理');
      final AiSummary first = await engine.summarize(article);
      expect(first.summary, isNotEmpty);
      expect(first.provider, contains('本地抽取式'));
      expect(first.fromCache, isFalse);

      final AiSummary second = await engine.summarize(article);
      expect(second.fromCache, isTrue);
      expect(second.summary, first.summary);
    });

    test('sends a structured prompt to a provider', () async {
      final _RecordingProvider provider = _RecordingProvider();
      final AiEngine engine = AiEngine(provider: provider);
      await engine.summarize(_article(id: 'a1', title: '量子纠错'));
      expect(provider.lastSystem, contains('SIGNALIS'));
      expect(provider.lastUser, contains('量子纠错'));
    });
  });

  group('AiEngine.clusterEvents', () {
    test('groups similar titles in the same category', () {
      final AiEngine engine = AiEngine();
      final List<EventCluster> clusters = engine.clusterEvents(<Article>[
        _article(id: '1', title: 'OpenAI 发布新的推理模型'),
        _article(id: '2', title: 'OpenAI 推理模型评测结果'),
        _article(id: '3', title: '量子计算机新进展', category: SignalCategory.quantum),
      ]);
      expect(clusters, isNotEmpty);
      final EventCluster ai = clusters.firstWhere(
        (EventCluster c) => c.category == SignalCategory.ai,
      );
      expect(ai.articles.length, greaterThanOrEqualTo(2));
    });

    test('falls back to single articles when nothing clusters', () {
      final AiEngine engine = AiEngine();
      final List<EventCluster> clusters = engine.clusterEvents(<Article>[
        _article(id: '1', title: '完全无关的主题甲'),
        _article(
            id: '2',
            title: 'Quantum chip milestone',
            category: SignalCategory.quantum),
      ]);
      expect(clusters, isNotEmpty);
      expect(clusters.length, lessThanOrEqualTo(5));
    });
  });

  group('AiEngine.analyzeTrends', () {
    test('computes recent vs previous windows', () {
      final DateTime now = DateTime(2026, 12, 5);
      final AiEngine engine = AiEngine(clock: () => now);
      final List<CategoryTrend> trends = engine.analyzeTrends(<Article>[
        _article(id: '1', title: 'a', date: now),
        _article(
            id: '2', title: 'b', date: now.subtract(const Duration(days: 1))),
        _article(
            id: '3', title: 'c', date: now.subtract(const Duration(days: 10))),
        _article(
            id: '4', title: 'd', date: now.subtract(const Duration(days: 11))),
      ]);
      expect(trends, hasLength(1));
      final CategoryTrend trend = trends.single;
      expect(trend.recent, 2);
      expect(trend.previous, 2);
      expect(trend.momentum, 0);
      expect(trend.points, hasLength(7));
    });

    test('positive momentum when recent exceeds previous', () {
      final DateTime now = DateTime(2026, 12, 5);
      final AiEngine engine = AiEngine(clock: () => now);
      final List<CategoryTrend> trends = engine.analyzeTrends(<Article>[
        _article(id: '1', title: 'a', date: now),
        _article(id: '2', title: 'b', date: now),
        _article(id: '3', title: 'c', date: now),
        _article(
            id: '4', title: 'd', date: now.subtract(const Duration(days: 9))),
      ]);
      expect(trends.single.momentum, greaterThan(0));
    });
  });

  group('AiEngine.recommend', () {
    test('prioritises affinity categories and excludes read items', () {
      final DateTime now = DateTime(2026, 12, 5);
      final AiEngine engine = AiEngine(clock: () => now);
      final List<Article> articles = <Article>[
        _article(id: 'read', title: '已读 AI', category: SignalCategory.ai),
        _article(
            id: 'ai1',
            title: 'AI 新信号',
            category: SignalCategory.ai,
            confidence: 0.9),
        _article(
          id: 'bio1',
          title: '生物新信号',
          category: SignalCategory.biotech,
          confidence: 0.9,
        ),
      ];
      final List<Recommendation> picks = engine.recommend(
        articles,
        readIds: <String>{'read'},
        favoriteIds: <String>{'read'},
      );
      expect(picks.map((Recommendation r) => r.article.id),
          isNot(contains('read')));
      expect(picks.first.article.id, 'ai1');
      expect(picks.first.reason, contains('AI'));
    });
  });
}

class _RecordingProvider implements AiProvider {
  String lastSystem = '';
  String lastUser = '';

  @override
  AiProviderInfo get info => const AiProviderInfo(
        id: 'recording',
        name: 'Recording',
        requiresKey: false,
        requiresEndpoint: false,
      );

  @override
  Future<String> complete({
    required String systemPrompt,
    required String userPrompt,
    double temperature = 0.3,
  }) async {
    lastSystem = systemPrompt;
    lastUser = userPrompt;
    return '录制摘要';
  }
}
