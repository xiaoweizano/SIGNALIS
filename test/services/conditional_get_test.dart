import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/models/feed_source.dart';
import 'package:signalis/services/net/fetch_client.dart';
import 'package:signalis/services/rss/rss_engine.dart';

class _ConditionalFetcher implements HttpFetcher {
  int fullGets = 0;
  int notModified = 0;

  String? serverEtag;
  String? serverLastModified;

  @override
  Future<FetchResult> get(
    Uri uri, {
    String? etag,
    String? lastModified,
    Map<String, String> headers = const <String, String>{},
  }) async {
    // Simulate a server that honours If-None-Match: the first request is a
    // full 200 with validators; repeats with the same etag return 304.
    if (etag != null && etag == serverEtag) {
      notModified++;
      return const FetchResult(statusCode: 304, body: '');
    }
    fullGets++;
    serverEtag = 'W/"abc-123"';
    serverLastModified = 'Wed, 05 Dec 2026 10:00:00 GMT';
    return FetchResult(
      statusCode: 200,
      body: '''
<rss version="2.0"><channel><title>Conditional Feed</title>
<item>
  <title>后量子密码迁移的新工具发布</title>
  <link>https://example.com/pqc-tool-1</link>
  <guid>pqc-1</guid>
  <description>帮助企业盘点密码资产的命令行工具。</description>
  <pubDate>Wed, 05 Dec 2026 08:00:00 GMT</pubDate>
</item>
</channel></rss>
''',
      etag: serverEtag,
      lastModified: serverLastModified,
    );
  }
}

void main() {
  test('conditional GET persists validators and skips on 304', () async {
    final _ConditionalFetcher fetcher = _ConditionalFetcher();
    final RssEngine engine = RssEngine(client: fetcher);

    FeedSource source = const FeedSource(
      id: 'src-cond',
      name: 'Conditional',
      url: 'https://example.com/feed.xml',
      kind: SourceKind.rss,
      category: '安全',
      enabled: true,
      health: SourceHealth.online,
      lastFetchedAt: null,
      articlesToday: 0,
    );

    // First sync: full 200 with validators.
    final FeedSyncResult first = await engine.sync(
      source: source,
      existing: const <Article>[],
      fetchFullText: false,
    );
    expect(first.succeeded, isTrue);
    expect(first.articles, hasLength(1));
    expect(first.newValidators, isTrue);
    expect(first.etag, 'W/"abc-123"');

    // Persist the validators the way AppStore does.
    source = source.copyWith(
      etag: first.etag,
      lastModified: first.lastModified,
    );

    // Second sync: server replies 304 because validators match.
    final FeedSyncResult second = await engine.sync(
      source: source,
      existing: first.articles,
      fetchFullText: false,
    );
    expect(second.notModified, isTrue);
    expect(second.articles, isEmpty);
    expect(fetcher.fullGets, 1);
    expect(fetcher.notModified, 1);
  });
}
