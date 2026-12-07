import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/data/repositories/signalis_repository.dart';
import 'package:signalis/models/feed_source.dart';
import 'package:signalis/services/rss/opml_service.dart';
import 'package:signalis/state/app_store.dart';

const String _opml = '''<?xml version="1.0" encoding="UTF-8"?>
<opml version="2.0">
  <head><title>Test</title></head>
  <body>
    <outline text="科技">
      <outline type="rss" text="Hacker News" xmlUrl="https://hnrss.org/frontpage"/>
      <outline type="atom" title="GitHub Blog" xmlUrl="https://github.blog/feed/"/>
    </outline>
    <outline text="No URL"/>
  </body>
</opml>''';

void main() {
  group('OpmlService', () {
    const OpmlService service = OpmlService();

    test('parses feeds and skips outlines without xmlUrl', () {
      final List<FeedSource> sources = service.parse(_opml);
      expect(sources, hasLength(2));
      expect(sources.first.name, 'Hacker News');
      expect(sources.first.url, 'https://hnrss.org/frontpage');
      expect(sources.last.kind, SourceKind.atom);
    });

    test('decodes XML entities in attributes', () {
      final List<FeedSource> sources = service.parse(
        '<outline text="A &amp; B" xmlUrl="https://x.com/feed?a=1&amp;b=2"/>',
      );
      expect(sources.single.name, 'A & B');
      expect(sources.single.url, 'https://x.com/feed?a=1&b=2');
    });

    test('round-trips through export and parse', () {
      final List<FeedSource> original = <FeedSource>[
        const FeedSource(
          id: 'a',
          name: 'Feed <A>',
          url: 'https://a.com/rss',
          kind: SourceKind.rss,
          category: 'AI',
          enabled: true,
          health: SourceHealth.online,
          lastFetchedAt: null,
          articlesToday: 0,
        ),
      ];
      final String xml = service.export(original);
      expect(xml, contains('<opml version="2.0">'));
      expect(xml, contains('xmlUrl="https://a.com/rss"'));
      final List<FeedSource> reparsed = service.parse(xml);
      expect(reparsed.single.name, 'Feed <A>');
      expect(reparsed.single.url, 'https://a.com/rss');
      expect(reparsed.single.category, 'AI');
    });
  });

  group('AppStore source management', () {
    late AppStore store;

    setUp(() {
      store = AppStore(repository: InMemoryMutableRepository());
    });

    tearDown(() => store.dispose());

    test('adds valid sources and rejects duplicates/invalid URLs', () {
      final int before = store.sources.length;
      expect(
        store.addSource(name: 'New', url: 'https://example.com/feed.xml'),
        isTrue,
      );
      expect(store.sources, hasLength(before + 1));
      expect(
        store.addSource(name: 'Dup', url: 'https://example.com/feed.xml'),
        isFalse,
      );
      expect(store.addSource(name: 'Bad', url: 'not-a-url'), isFalse);
    });

    test('removes sources and their articles', () {
      final String id = store.sources.first.id;
      store.removeSource(id);
      expect(store.sources.any((FeedSource s) => s.id == id), isFalse);
      expect(store.articles.any((dynamic a) => a.sourceId == id), isFalse);
    });

    test('imports OPML and reports the count', () {
      final int before = store.sources.length;
      final int added = store.importOpml(_opml);
      expect(added, 2);
      expect(store.sources, hasLength(before + 2));
      expect(store.importOpml(_opml), 0, reason: 'duplicates are rejected');
    });

    test('exports current subscriptions as OPML', () {
      final String xml = store.exportOpml();
      expect(xml, contains('https://arxiv.org/rss/cs.AI'));
      expect(xml, contains('</opml>'));
    });
  });
}
