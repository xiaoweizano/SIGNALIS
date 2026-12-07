import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/data/local/briefing_repository.dart';
import 'package:signalis/data/local/json_file_store.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/models/briefing.dart';
import 'package:signalis/services/ai/ai_provider.dart';
import 'package:signalis/services/briefing/briefing_service.dart';
import 'package:signalis/services/briefing/briefing_store.dart';

Article _article({
  required String id,
  required SignalCategory category,
  double confidence = 0.8,
  DateTime? date,
}) {
  return Article(
    id: id,
    sourceId: 'src',
    sourceName: 'Source',
    title: '标题 $id',
    summary: '这是 $id 的摘要内容，足够长以便生成简报。',
    content: '这是 $id 的正文。',
    author: 'A',
    publishedAt: date ?? DateTime(2026, 12, 5, 9),
    category: category,
    tags: const <String>['t'],
    confidence: confidence,
    momentum: 0,
    language: 'zh',
  );
}

void main() {
  group('BriefingService', () {
    const BriefingService service = BriefingService();
    final DateTime date = DateTime(2026, 12, 5);

    test('builds a grouped rule briefing', () {
      final Briefing briefing = service.buildRuleBriefing(
        articles: <Article>[
          _article(id: 'a1', category: SignalCategory.ai, confidence: 0.9),
          _article(id: 'a2', category: SignalCategory.ai, confidence: 0.8),
          _article(id: 'a3', category: SignalCategory.chips, confidence: 0.7),
        ],
        date: date,
      );
      expect(briefing.kind, BriefingKind.ruleBased);
      expect(briefing.markdown, contains('# SIGNALIS 每日简报'));
      expect(briefing.markdown, contains('## AI 与模型'));
      expect(briefing.markdown, contains('## 半导体'));
      expect(briefing.markdown, contains('## 下一步关注'));
      expect(briefing.articleIds, hasLength(3));
      expect(briefing.status, BriefingStatus.draft);
    });

    test('handles an empty article set', () {
      final Briefing briefing =
          service.buildRuleBriefing(articles: <Article>[], date: date);
      expect(briefing.markdown, contains('今日暂无高置信信号'));
      expect(briefing.articleIds, isEmpty);
    });

    test('exports plain text and html', () {
      final Briefing briefing = service.buildRuleBriefing(
        articles: <Article>[
          _article(id: 'a1', category: SignalCategory.ai),
        ],
        date: date,
      );
      final String text = service.toPlainText(briefing);
      expect(text, isNot(contains('# ')));
      expect(text, contains('·'));

      final String html = service.toHtml(briefing);
      expect(html, startsWith('<!DOCTYPE html>'));
      expect(html, contains('<h1>'));
      expect(html, contains('<h2>'));
      expect(html, contains('</html>'));
    });

    test('escapes html in titles', () {
      final Briefing briefing = Briefing(
        id: 'b',
        date: date,
        kind: BriefingKind.ruleBased,
        title: '<script>alert(1)</script>',
        markdown: '# <b>x</b>',
        articleIds: const <String>[],
        status: BriefingStatus.draft,
        createdAt: date,
      );
      final String html = service.toHtml(briefing);
      expect(html, isNot(contains('<script>')));
      expect(html, contains('&lt;script&gt;'));
    });
  });

  group('BriefingStore', () {
    test('generates, edits, publishes and archives', () {
      final BriefingStore store = BriefingStore();
      final Briefing briefing = store.generateRule(
        articles: <Article>[
          _article(id: 'a1', category: SignalCategory.ai),
        ],
        date: DateTime(2026, 12, 5),
      );
      expect(store.latest!.id, briefing.id);

      final Briefing edited =
          store.updateMarkdown(briefing.id, '${briefing.markdown}\n新增内容');
      expect(edited.markdown, contains('新增内容'));

      final Briefing published =
          store.setStatus(briefing.id, BriefingStatus.published);
      expect(published.status, BriefingStatus.published);

      final Briefing archived =
          store.setStatus(briefing.id, BriefingStatus.archived);
      expect(archived.status, BriefingStatus.archived);
    });

    test('extractive AI provider produces a deterministic digest', () async {
      final BriefingStore store = BriefingStore();
      final Briefing briefing = await store.generateAi(
        articles: <Article>[
          _article(id: 'a1', category: SignalCategory.ai),
          _article(id: 'a2', category: SignalCategory.chips),
        ],
        date: DateTime(2026, 12, 5),
      );
      expect(briefing.kind, BriefingKind.ai);
      expect(briefing.markdown, contains('- '));
      expect(store.aiProvider.info.id, 'extractive');
    });

    test('injected AI provider receives prompts', () async {
      final _RecordingAiProvider provider = _RecordingAiProvider();
      final BriefingStore store = BriefingStore(aiProvider: provider);
      await store.generateAi(
        articles: <Article>[
          _article(id: 'a1', category: SignalCategory.ai),
        ],
        date: DateTime(2026, 12, 5),
      );
      expect(provider.calls, 1);
      expect(provider.lastUserPrompt, contains('标题 a1'));
      expect(provider.lastSystemPrompt, contains('SIGNALIS'));
    });

    test('exports all formats to disk', () async {
      final BriefingStore store = BriefingStore();
      final Briefing briefing = store.generateRule(
        articles: <Article>[
          _article(id: 'a1', category: SignalCategory.ai),
        ],
        date: DateTime(2026, 12, 5),
      );
      for (final ExportFormat format in ExportFormat.values) {
        final String path = await store.export(briefing, format);
        final File file = File(path);
        expect(file.existsSync(), isTrue, reason: 'missing $path');
        expect(file.lengthSync(), greaterThan(0));
      }
    });
  });
  test('briefings persist across store instances', () async {
    final Directory dir = Directory.systemTemp.createTempSync('signalis_br_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final File file = File('${dir.path}/briefings.json');

    final BriefingStore first = BriefingStore(
      repository: BriefingRepository(store: JsonFileStore(file)),
    );
    final Briefing generated = first.generateRule(
      articles: <Article>[_article(id: 'a1', category: SignalCategory.ai)],
      date: DateTime(2026, 12, 5),
    );
    first.setStatus(generated.id, BriefingStatus.archived);
    await first.flush();

    final BriefingStore second = BriefingStore(
      repository: BriefingRepository(store: JsonFileStore(file)),
    );
    await second.load();
    expect(second.briefings, hasLength(1));
    expect(second.latest!.status, BriefingStatus.archived);
    expect(second.latest!.markdown, contains('SIGNALIS'));
  });
}

class _RecordingAiProvider implements AiProvider {
  int calls = 0;
  String lastSystemPrompt = '';
  String lastUserPrompt = '';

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
    calls++;
    lastSystemPrompt = systemPrompt;
    lastUserPrompt = userPrompt;
    return '## 重点信号\n- 测试摘要';
  }
}
