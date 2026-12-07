import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/services/ai/ai_engine.dart';
import 'package:signalis/services/ai/ai_provider.dart';

Article _article(String id) => Article(
      id: id,
      sourceId: 'src',
      sourceName: 'Test Source',
      title: '标题 $id',
      summary: '摘要内容足够长以便生成摘要。',
      content: '正文内容，包含足够的信息。',
      author: 'A',
      publishedAt: DateTime(2026, 12, 5),
      category: SignalCategory.ai,
      tags: const <String>[],
      confidence: 0.9,
      momentum: 0,
      language: 'zh',
      url: 'https://example.com/$id',
    );

/// Paid provider whose calls are counted so budget behaviour is observable.
class _PaidProvider implements AiProvider {
  _PaidProvider();

  int calls = 0;

  @override
  AiProviderInfo get info => const AiProviderInfo(
        id: 'paid',
        name: 'Paid',
        requiresKey: true,
        requiresEndpoint: true,
      );

  @override
  Future<String> complete({
    required String systemPrompt,
    required String userPrompt,
    double temperature = 0.3,
  }) async {
    calls++;
    return 'AI 摘要';
  }
}

void main() {
  test('summary carries evidence back to the article', () async {
    final AiEngine engine = AiEngine(clock: () => DateTime(2026, 12, 5));
    final AiSummary summary = await engine.summarize(_article('a1'));
    expect(summary.evidence, isNotNull);
    final AiEvidence evidence = summary.evidence!.single;
    expect(evidence.articleId, 'a1');
    expect(evidence.title, '标题 a1');
    expect(evidence.sourceName, 'Test Source');
    expect(evidence.url, 'https://example.com/a1');
  });

  test(
    'paid provider is throttled by the minimum call interval',
    () async {
      final _PaidProvider provider = _PaidProvider();
      final AiEngine engine = AiEngine(
        provider: provider,
        clock: () => DateTime(2026, 12, 5, 10, 0, 0),
      );
      final AiSummary first = await engine.summarize(_article('a1'));
      expect(first.provider, 'Paid');
      expect(provider.calls, 1);
      expect(engine.callsToday, 1);

      // Same clock instant: the second call is within minCallInterval, so it
      // must degrade instead of calling the paid provider again.
      final AiSummary second = await engine.summarize(_article('a2'));
      expect(provider.calls, 1);
      expect(second.provider, contains('预算保护'));
      expect(engine.skippedForBudget, 1);
    },
  );

  test(
    'paid provider stops at the daily call limit',
    () async {
      final _PaidProvider provider = _PaidProvider();
      DateTime now = DateTime(2026, 12, 5, 9, 0, 0);
      final AiEngine engine = AiEngine(
        provider: provider,
        clock: () => now,
      );
      // Advance the clock by 3s per call so the interval gate does not trigger.
      for (int i = 0; i < AiEngine.dailyCallLimit; i++) {
        now = now.add(const Duration(seconds: 3));
        await engine.summarize(_article('a$i'));
      }
      expect(provider.calls, AiEngine.dailyCallLimit);
      now = now.add(const Duration(seconds: 3));
      final AiSummary overBudget = await engine.summarize(_article('over'));
      expect(overBudget.provider, contains('预算保护'));
      expect(provider.calls, AiEngine.dailyCallLimit);
    },
  );

  test('free provider is not throttled', () async {
    final AiEngine engine = AiEngine(clock: () => DateTime(2026, 12, 5));
    await engine.summarize(_article('a1'));
    await engine.summarize(_article('a2'));
    expect(engine.callsToday, 0);
    expect(engine.skippedForBudget, 0);
  });

  test('budget counters reset on a new day', () async {
    final _PaidProvider provider = _PaidProvider();
    DateTime now = DateTime(2026, 12, 5, 9);
    final AiEngine engine = AiEngine(provider: provider, clock: () => now);
    await engine.summarize(_article('a1'));
    expect(engine.callsToday, 1);
    now = DateTime(2026, 12, 6, 9);
    // New day resets the counter before the next check.
    expect(engine.canCallProvider, isTrue);
    expect(engine.callsToday, 0);
  });
}
