// Live network test. Skipped unless SIGNALIS_LIVE_TEST=1 is set, because CI
// and restricted networks cannot reach external feeds.
@TestOn('dart-vm')
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/models/feed_source.dart';
import 'package:signalis/services/rss/rss_engine.dart';

void main() {
  test(
    'live RSS fetch works through proxy',
    () async {
      final RssEngine engine = RssEngine();
      addTearDown(engine.close);
      final FeedSyncResult result = await engine.sync(
        source: const FeedSource(
          id: 'live-hn',
          name: 'Hacker News',
          url: 'https://hnrss.org/frontpage',
          kind: SourceKind.rss,
          category: '科技',
          enabled: true,
          health: SourceHealth.online,
          lastFetchedAt: null,
          articlesToday: 0,
        ),
        existing: const <Article>[],
        maxItems: 8,
        fetchFullText: false,
      );
      // ignore: avoid_print
      print('succeeded=${result.succeeded} error=${result.error} '
          'articles=${result.articles.length} skipped=${result.skipped} '
          'elapsed=${result.elapsed.inMilliseconds}ms');
      for (final Article article in result.articles.take(3)) {
        // ignore: avoid_print
        print('  - [${article.category.label}] ${article.title}');
      }
      expect(result.succeeded, isTrue);
      expect(result.articles, isNotEmpty);
      expect(result.articles.first.title, isNotEmpty);
    },
    timeout: const Timeout(Duration(minutes: 2)),
    skip: Platform.environment['SIGNALIS_LIVE_TEST'] != '1'
        ? 'set SIGNALIS_LIVE_TEST=1 to run live network tests'
        : false,
  );
}
