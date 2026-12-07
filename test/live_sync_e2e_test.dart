// End-to-end live test: real sources → RssEngine → AppStore merge → snapshot.
// Skipped unless SIGNALIS_LIVE_TEST=1.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/data/local/json_file_store.dart';
import 'package:signalis/data/local/local_snapshot_store.dart';
import 'package:signalis/data/repositories/signalis_repository.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/models/feed_source.dart';
import 'package:signalis/state/app_store.dart';

void main() {
  test(
    'app store syncs live sources and persists a snapshot',
    () async {
      final Directory temp =
          Directory.systemTemp.createTempSync('signalis_live_e2e_');
      addTearDown(() => temp.deleteSync(recursive: true));

      final InMemoryMutableRepository repository = InMemoryMutableRepository(
        sources: <FeedSource>[
          const FeedSource(
            id: 'src-hn',
            name: 'Hacker News',
            url: 'https://hnrss.org/frontpage',
            kind: SourceKind.rss,
            category: '科技',
            enabled: true,
            health: SourceHealth.online,
            lastFetchedAt: null,
            articlesToday: 0,
          ),
        ],
        articles: const <Article>[],
      );
      final LocalSnapshotStore snapshots = LocalSnapshotStore(
        store: JsonFileStore(File('${temp.path}/cache.json')),
      );
      final AppStore store = AppStore(
        repository: repository,
        snapshotStore: snapshots,
      );
      addTearDown(store.dispose);

      await store.syncSources();

      final List<Article> live =
          store.articles.where((Article a) => !a.isDemo).toList();
      // ignore: avoid_print
      print('live articles=${live.length} error=${store.lastSyncError} '
          'cache=${store.lastCacheSaveAt}');
      expect(live, isNotEmpty);
      expect(store.usingLiveData, isTrue);
      expect(File('${temp.path}/cache.json').existsSync(), isTrue);

      final LocalSnapshot? snapshot = await snapshots.load();
      expect(snapshot, isNotNull);
      expect(snapshot!.articles, isNotEmpty);
    },
    timeout: const Timeout(Duration(minutes: 3)),
    skip: Platform.environment['SIGNALIS_LIVE_TEST'] != '1'
        ? 'set SIGNALIS_LIVE_TEST=1 to run live network tests'
        : false,
  );
}
