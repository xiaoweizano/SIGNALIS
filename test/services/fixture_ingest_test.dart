import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/models/feed_source.dart';
import 'package:signalis/services/net/fetch_client.dart';
import 'package:signalis/services/rss/rss_engine.dart';

/// Replays a real HN front-page feed captured from the network so the full
/// RSS pipeline is exercised deterministically in CI.
class _FixtureFetcher implements HttpFetcher {
  _FixtureFetcher(this.feed);

  final String feed;
  int feedRequests = 0;

  @override
  Future<FetchResult> get(
    Uri uri, {
    String? etag,
    String? lastModified,
    Map<String, String> headers = const <String, String>{},
  }) async {
    if (uri.path.contains('rss') || !uri.path.contains('item')) {
      feedRequests++;
      return FetchResult(statusCode: 200, body: feed, etag: 'fixture-v1');
    }
    return const FetchResult(
      statusCode: 200,
      body: '<html><body><article><p>Fixture article body with enough text '
          'for the extractor to keep this paragraph.</p></article></body></html>',
    );
  }
}

void main() {
  test('parses and ingests the captured Hacker News feed', () async {
    final String feed =
        File('test/fixtures/hnrss-frontpage.xml').readAsStringSync();
    final _FixtureFetcher fetcher = _FixtureFetcher(feed);
    final RssEngine engine = RssEngine(client: fetcher);
    addTearDown(engine.close);

    const FeedSource source = FeedSource(
      id: 'src-hn',
      name: 'Hacker News',
      url: 'https://hnrss.org/frontpage',
      kind: SourceKind.rss,
      category: '科技',
      enabled: true,
      health: SourceHealth.online,
      lastFetchedAt: null,
      articlesToday: 0,
    );

    final FeedSyncResult result = await engine.sync(
      source: source,
      existing: const <Article>[],
      maxItems: 10,
      fetchFullText: false,
    );

    expect(result.succeeded, isTrue);
    expect(result.feedTitle, contains('Hacker News'));
    expect(result.articles, hasLength(10));
    final Article first = result.articles.first;
    expect(first.title, isNotEmpty);
    expect(first.url, isNotEmpty);
    expect(first.sourceId, 'src-hn');
    expect(first.titleFingerprint, isNotEmpty);
    expect(first.publishedAt.year, greaterThanOrEqualTo(2026));
    // Every accepted article has a usable category and confidence.
    for (final Article article in result.articles) {
      expect(article.confidence, inInclusiveRange(0, 1));
      expect(article.title, isNotEmpty);
    }

    // Re-sync against the same feed yields no new articles (dedup by URL/title).
    final FeedSyncResult again = await engine.sync(
      source: source,
      existing: result.articles,
      maxItems: 10,
      fetchFullText: false,
    );
    expect(again.articles, isEmpty);
    expect(again.skipped, greaterThan(0));
    expect(fetcher.feedRequests, 2);
  });
}
