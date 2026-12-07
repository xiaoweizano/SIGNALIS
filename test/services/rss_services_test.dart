import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/services/rss/article_extractor.dart';
import 'package:signalis/services/rss/classifier.dart';
import 'package:signalis/services/rss/deduplicator.dart';
import 'package:signalis/services/rss/full_text_index.dart';

void main() {
  group('ArticleExtractor', () {
    const ArticleExtractor extractor = ArticleExtractor();

    test('extracts paragraphs from article element', () {
      final String text = extractor.extract(
        '<html><head><style>.a{}</style></head><body>'
        '<nav>menu</nav><article>'
        '<h1>Title</h1>'
        '<p>First paragraph with enough words to be retained.</p>'
        '<p>Second paragraph also long enough for extraction.</p>'
        '<script>alert(1)</script>'
        '</article></body></html>',
      );
      expect(text, contains('First paragraph'));
      expect(text, contains('Second paragraph'));
      expect(text, isNot(contains('alert')));
      expect(text, isNot(contains('menu')));
    });

    test('handles empty input', () {
      expect(extractor.extract(''), '');
    });
  });

  group('RuleClassifier', () {
    const RuleClassifier classifier = RuleClassifier();

    test('classifies by keywords', () {
      expect(
        classifier.classify(title: '2nm GAA 良率突破 60%'),
        SignalCategory.chips,
      );
      expect(
        classifier.classify(title: '量子纠错实验取得进展'),
        SignalCategory.quantum,
      );
      expect(
        classifier.classify(title: '人形机器人进入仓储夜班'),
        SignalCategory.robotics,
      );
      expect(
        classifier.classify(title: 'Something unrelated'),
        SignalCategory.other,
      );
    });

    test('extracts tags from title', () {
      final List<String> tags = classifier.extractTags('多模态模型侧的推理优化');
      expect(tags, isNotEmpty);
      expect(tags.length, lessThanOrEqualTo(5));
    });
  });

  group('Deduplicator', () {
    const Deduplicator deduplicator = Deduplicator();

    test('normalizes URLs by dropping tracking params', () {
      expect(
        deduplicator
            .canonicalUrl('https://Example.com/a/?utm_source=x&b=1#top'),
        'https://example.com/a?b=1',
      );
    });

    test('detects duplicate titles', () {
      expect(
        deduplicator.isDuplicate(
          canonicalA: 'https://a.com/1',
          canonicalB: 'https://b.com/2',
          titleA: '端侧多模态模型进入 3B 时代',
          titleB: '端侧多模态模型进入 3B 时代',
        ),
        isTrue,
      );
      expect(
        deduplicator.isDuplicate(
          canonicalA: 'https://a.com/1',
          canonicalB: 'https://b.com/2',
          titleA: '端侧多模态模型进入 3B 时代',
          titleB: '量子纠错实验取得进展',
        ),
        isFalse,
      );
    });

    test('content hash is stable', () {
      expect(
        deduplicator.contentHash('Hello   World'),
        deduplicator.contentHash('hello world'),
      );
    });
  });

  group('FullTextIndex', () {
    test('indexes CJK and latin text', () {
      final FullTextIndex index = FullTextIndex();
      final Article article = Article(
        id: 'a1',
        sourceId: 's1',
        sourceName: 'Source',
        title: '端侧多模态推理',
        summary: '稀疏路由降低延迟',
        content: 'Sparse routing reduces latency for on-device models.',
        author: 'A',
        publishedAt: DateTime(2026),
        category: SignalCategory.ai,
        tags: const <String>['端侧'],
        confidence: 0.8,
        momentum: 0,
        language: 'zh',
      );
      index.add(article);
      expect(index.documentCount, 1);
      expect(index.search('多模态'), contains('a1'));
      expect(index.search('sparse routing'), contains('a1'));
      expect(index.search('不存在的词'), isEmpty);

      index.remove('a1');
      expect(index.search('多模态'), isEmpty);
    });
  });
}
