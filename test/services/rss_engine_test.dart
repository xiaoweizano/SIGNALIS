import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/data/local/json_file_store.dart';
import 'package:signalis/data/local/local_snapshot_store.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/models/feed_source.dart';
import 'package:signalis/services/net/fetch_client.dart';
import 'package:signalis/services/rss/rss_engine.dart';

const String _feed = '''
<rss version="2.0"><channel><title>Engine Feed</title>
<item>
  <title>芯片制程良率提升</title>
  <link>https://example.com/chip-1</link>
  <guid>chip-1</guid>
  <description>2nm GAA 良率突破，供应链开始扩产。</description>
  <pubDate>Wed, 04 Dec 2026 09:10:00 GMT</pubDate>
</item>
</channel></rss>
''';

class _StaticFetcher implements HttpFetcher {
  _StaticFetcher(this.feed, {this.statusCode = 200});

  final String feed;
  final int statusCode;
  int calls = 0;
  String? lastEtag;

  @override
  Future<FetchResult> get(
    Uri uri, {
    String? etag,
    String? lastModified,
    Map<String, String> headers = const <String, String>{},
  }) async {
    calls++;
    lastEtag = etag;
    if (etag != null && etag == 'v1') {
      return const FetchResult(statusCode: 304, body: '');
    }
    if (statusCode != 200) {
      return FetchResult(statusCode: statusCode, body: '');
    }
    if (uri.path.contains('article')) {
      return const FetchResult(
        statusCode: 200,
        body:
            '<html><body><article><p>Full article body text for extraction.</p></article></body></html>',
      );
    }
    return FetchResult(statusCode: 200, body: feed, etag: 'v1');
  }
}

void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('signalis_engine_test_');
  });

  tearDown(() {
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
  });

  FeedSource source({String url = 'https://example.com/feed.xml'}) =>
      FeedSource(
        id: 'src-test',
        name: 'Test Feed',
        url: url,
        kind: SourceKind.rss,
        category: 'AI',
        enabled: true,
        health: SourceHealth.online,
        lastFetchedAt: null,
        articlesToday: 0,
      );

  test('sync parses, extracts and classifies new articles', () async {
    final RssEngine engine = RssEngine(client: _StaticFetcher(_feed));
    addTearDown(engine.close);
    final FeedSyncResult result =
        await engine.sync(source: source(), existing: <Article>[]);
    expect(result.succeeded, isTrue);
    expect(result.articles, hasLength(1));
    final Article article = result.articles.single;
    expect(article.title, contains('芯片'));
    expect(article.category, SignalCategory.chips);
    expect(article.sourceId, 'src-test');
    expect(article.confidence, greaterThan(0.5));
  });

  test('second sync skips duplicates', () async {
    final RssEngine engine = RssEngine(client: _StaticFetcher(_feed));
    addTearDown(engine.close);
    final FeedSyncResult first =
        await engine.sync(source: source(), existing: <Article>[]);
    final FeedSyncResult second = await engine.sync(
      source: source(),
      existing: first.articles,
    );
    expect(second.articles, isEmpty);
    expect(second.skipped, greaterThan(0));
  });

  test('conditional GET returns not modified', () async {
    final _StaticFetcher fetcher = _StaticFetcher(_feed);
    final RssEngine engine = RssEngine(client: fetcher);
    addTearDown(engine.close);
    final FeedSyncResult result = await engine.sync(
      source: source(),
      existing: <Article>[],
      etag: 'v1',
    );
    expect(result.articles, isEmpty);
    expect(result.error, isNull);
  });

  test('HTTP errors surface as failures', () async {
    final RssEngine engine = RssEngine(
      client: _StaticFetcher(_feed, statusCode: 500),
    );
    addTearDown(engine.close);
    final FeedSyncResult result =
        await engine.sync(source: source(), existing: <Article>[]);
    expect(result.succeeded, isFalse);
    expect(result.error, contains('500'));
  });

  test('snapshot round-trips articles and sources', () async {
    final LocalSnapshotStore store = LocalSnapshotStore(
      store: JsonFileStore(File('${directory.path}/cache.json')),
    );
    final FeedSource sourceItem = source();
    final Article article = Article(
      id: 'a1',
      sourceId: 'src-test',
      sourceName: 'Test Feed',
      title: '标题',
      summary: '摘要',
      content: '正文',
      author: 'A',
      publishedAt: DateTime(2026, 12, 4),
      category: SignalCategory.ai,
      tags: const <String>['t'],
      confidence: 0.9,
      momentum: 0,
      language: 'zh',
      titleFingerprint: 'fp',
      url: 'https://example.com/chip-1',
    );
    await store
        .save(articles: <Article>[article], sources: <FeedSource>[sourceItem]);

    final LocalSnapshot? snapshot = await store.load();
    expect(snapshot, isNotNull);
    expect(snapshot!.articles.single.title, '标题');
    expect(snapshot.articles.single.category, SignalCategory.ai);
    expect(snapshot.sources.single.name, 'Test Feed');
  });
}
