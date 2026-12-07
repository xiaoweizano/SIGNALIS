import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/data/local/json_file_store.dart';
import 'package:signalis/data/local/local_snapshot_store.dart';
import 'package:signalis/data/repositories/signalis_repository.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/models/briefing.dart';
import 'package:signalis/models/feed_source.dart';
import 'package:signalis/services/net/fetch_client.dart';
import 'package:signalis/services/rss/rss_engine.dart';
import 'package:signalis/state/app_store.dart';

void main() {
  late AppStore store;

  setUp(() {
    store = AppStore(repository: InMemoryMutableRepository());
  });

  tearDown(() {
    store.dispose();
  });

  test('loads seeded intelligence', () {
    expect(store.articles.length, greaterThanOrEqualTo(10));
    expect(store.sources.length, greaterThanOrEqualTo(6));
    expect(store.repos.length, greaterThanOrEqualTo(6));
    expect(store.onlineSourceCount, greaterThan(0));
    expect(store.topSignals(3), hasLength(3));
  });

  test('filters by category and query', () {
    store.selectCategory(SignalCategory.ai);
    expect(
      store.filteredArticles.every(
        (Article article) => article.category == SignalCategory.ai,
      ),
      isTrue,
    );

    store.setQuery('多模态');
    expect(store.filteredArticles, isNotEmpty);
    expect(
      store.filteredArticles.every(
        (Article article) =>
            article.title.contains('多模态') ||
            article.summary.contains('多模态') ||
            article.tags.any((String tag) => tag.contains('多模态')),
      ),
      isTrue,
    );

    store.setQuery('不会匹配的关键词-xyz');
    expect(store.filteredArticles, isEmpty);
  });

  test('tracks favorites, read later and reading history', () {
    final Article article = store.articles.first;
    expect(store.isFavorite(article.id), isFalse);

    store.toggleFavorite(article.id);
    expect(store.isFavorite(article.id), isTrue);
    expect(
      store.favorites.map((Article item) => item.id),
      contains(article.id),
    );

    store.toggleReadLater(article.id);
    expect(store.isReadLater(article.id), isTrue);
    expect(
      store.readLater.map((Article item) => item.id),
      contains(article.id),
    );

    store.markRead(article.id);
    expect(store.isRead(article.id), isTrue);
    expect(
      store.readHistory.map((Article item) => item.id),
      contains(article.id),
    );

    store.toggleFavorite(article.id);
    expect(store.isFavorite(article.id), isFalse);
  });

  test('generates a rule-based briefing from top signals', () async {
    expect(store.briefing, isNull);
    final Briefing briefing = await store.generateBriefing();
    expect(store.briefing, isNotNull);
    expect(briefing.articleIds, isNotEmpty);
    expect(briefing.markdown, contains('SIGNALIS 每日简报'));
    expect(briefing.markdown, contains('## '));
    expect(store.allBriefings, isNotEmpty);
  });

  test('toggles sources and follows repositories', () {
    final String sourceId = store.sources.first.id;
    store.toggleSource(sourceId);
    expect(store.sourceById(sourceId)!.enabled, isFalse);
    store.toggleSource(sourceId);
    expect(store.sourceById(sourceId)!.enabled, isTrue);

    final String repoId = store.repos.first.id;
    final bool before = store.repos.first.followed;
    store.toggleFollow(repoId);
    expect(
      store.repos.firstWhere((repo) => repo.id == repoId).followed,
      !before,
    );
  });

  test('syncs feeds through the injected engine', () async {
    final _FakeFetcher fetcher = _FakeFetcher();
    final InMemoryMutableRepository repository = InMemoryMutableRepository();
    final LocalSnapshotStore snapshots = LocalSnapshotStore(
      store: JsonFileStore(File(
          '${Directory.systemTemp.path}/signalis_sync_${DateTime.now().microsecondsSinceEpoch}.json')),
    );
    final AppStore syncStore = AppStore(
      repository: repository,
      rssEngine: RssEngine(client: fetcher),
      snapshotStore: snapshots,
    );
    addTearDown(syncStore.dispose);

    final List<FeedSource> disabled = syncStore.sources
        .map((FeedSource source) => source.copyWith(enabled: false))
        .toList();
    expect(disabled, isNotEmpty);
    for (final FeedSource source in syncStore.sources) {
      if (source.enabled) {
        syncStore.toggleSource(source.id);
      }
    }

    await syncStore.syncSources();
    expect(syncStore.articles.where((Article article) => !article.isDemo),
        isEmpty);

    syncStore.toggleSource(syncStore.sources.first.id);
    await syncStore.syncSources();
    expect(syncStore.usingLiveData, isTrue);
    expect(fetcher.calls, greaterThan(0));
  });

  test('full-text search matches content beyond title/summary', () {
    // "骁龙" only appears in the seed article's body.
    store.setQuery('骁龙');
    expect(store.filteredArticles, isNotEmpty);
    expect(
      store.filteredArticles.first.content,
      contains('骁龙'),
    );

    store.setQuery('量化后的模型');
    expect(store.filteredArticles, isNotEmpty);

    store.setQuery('完全不存在的词abcxyz');
    expect(store.filteredArticles, isEmpty);
  });

  test('search composes with category filter', () {
    store.setQuery('模型');
    final int all = store.filteredArticles.length;
    store.selectCategory(SignalCategory.ai);
    expect(store.filteredArticles.length, lessThanOrEqualTo(all));
    expect(
      store.filteredArticles.every(
        (Article article) => article.category == SignalCategory.ai,
      ),
      isTrue,
    );
  });

  test('translation settings persist and reload', () async {
    final Directory dir =
        Directory.systemTemp.createTempSync('signalis_settings_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final File settingsFile = File('${dir.path}/settings.json');

    final JsonFileStore settingsStore = JsonFileStore(settingsFile);
    final AppStore first = AppStore(
      repository: InMemoryMutableRepository(),
      settingsStore: settingsStore,
      snapshotStore:
          LocalSnapshotStore(store: JsonFileStore(File('${dir.path}/c.json'))),
    );
    addTearDown(first.dispose);
    await first.loadSettings();
    first.setTranslationTarget('en');
    first.setTranslationProvider('libretranslate');
    first.setTranslationEndpoint('https://translate.example.com');
    // Wait for the debounced save.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(settingsFile.existsSync(), isTrue);
    final Map<String, dynamic> persisted =
        jsonDecode(settingsFile.readAsStringSync()) as Map<String, dynamic>;
    expect(
      persisted['translation']['providerId'],
      'libretranslate',
    );
    expect(persisted['translation']['targetLanguage'], 'en');

    final AppStore second = AppStore(
      repository: InMemoryMutableRepository(),
      settingsStore: settingsStore,
      snapshotStore:
          LocalSnapshotStore(store: JsonFileStore(File('${dir.path}/c2.json'))),
    );
    addTearDown(second.dispose);
    await second.loadSettings();
    expect(second.translationSettings.providerId, 'libretranslate');
    expect(second.translationSettings.targetLanguage, 'en');
    expect(
        second.translationSettings.endpoint, 'https://translate.example.com');
  });
}

class _FakeFetcher implements HttpFetcher {
  int calls = 0;

  @override
  Future<FetchResult> get(
    Uri uri, {
    String? etag,
    String? lastModified,
    Map<String, String> headers = const <String, String>{},
  }) async {
    calls++;
    if (uri.path.endsWith('.xml') || uri.path.contains('rss')) {
      return FetchResult(
        statusCode: 200,
        body: '''
<rss version="2.0"><channel><title>Fake Feed</title>
<item>
  <title>量子计算新突破：逻辑量子比特寿命提升</title>
  <link>https://example.com/quantum-1</link>
  <guid>quantum-1</guid>
  <description>研究团队公布了新的量子纠错结果，逻辑量子比特寿命显著提升。</description>
  <pubDate>Wed, 04 Dec 2026 09:10:00 GMT</pubDate>
</item>
<item>
  <title>Open source agents improve repository benchmarks</title>
  <link>https://example.com/agents-1</link>
  <guid>agents-1</guid>
  <description>Open coding agents keep closing the gap with closed models.</description>
  <pubDate>Wed, 04 Dec 2026 08:10:00 GMT</pubDate>
</item>
</channel></rss>
''',
      );
    }
    return const FetchResult(
      statusCode: 200,
      body:
          '<html><body><article><p>Full text body for the article extraction path.</p></article></body></html>',
    );
  }
}
