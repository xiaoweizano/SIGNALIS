import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/app_paths.dart';
import '../core/clock.dart';
import '../core/sensitive.dart';
import '../core/stable_hash.dart';
import '../core/strings.dart';
import '../data/local/json_file_store.dart';
import '../data/local/local_snapshot_store.dart';
import '../data/local/ai_summary_store.dart';
import '../data/local/backup_service.dart';
import '../data/local/github_follow_store.dart';
import '../data/local/local_source_store.dart';
import '../data/repositories/signalis_repository.dart';
import '../models/app_section.dart';
import '../models/article.dart';
import '../models/briefing.dart';
import '../models/feed_source.dart';
import '../models/repo.dart';
import '../services/briefing/briefing_store.dart';
import '../services/ai/ai_engine.dart';
import '../services/ai/ai_provider.dart';
import '../services/github/github_client.dart';
import '../services/library/library_service.dart';
import '../services/github/star_snapshots.dart';
import '../services/rss/full_text_index.dart';
import '../services/rss/opml_service.dart';
import '../services/rss/rss_engine.dart';
import '../services/rss/sync_failure_log.dart';
import '../services/tray/tray_service.dart';
import '../services/security/secure_key_store.dart';
import '../services/translate/translation_engine.dart';
import '../services/translate/translation_providers.dart';
import '../services/translate/translation_support.dart';
import '../services/translate/translation_transport.dart';
import 'translation_settings.dart';

class AppStore extends ChangeNotifier {
  AppStore({
    MutableSignalisRepository? repository,
    RssEngine? rssEngine,
    LocalSnapshotStore? snapshotStore,
    TranslationTransport? translationTransport,
    SecureKeyStore? keyStore,
    GitHubRadar? githubRadar,
    BriefingStore? briefingStore,
    AiEngine? aiEngine,
    LibraryService? libraryService,
    JsonFileStore? settingsStore,
  })  : _repository = repository ?? InMemoryMutableRepository(),
        _rss = rssEngine ?? RssEngine(),
        _snapshots = snapshotStore ?? LocalSnapshotStore(),
        _keys = keyStore ?? createSecureKeyStore(),
        _translationTransport =
            translationTransport ?? HttpTranslationTransport(),
        _settingsStore =
            settingsStore ?? defaultJsonStore('signalis-settings.json'),
        _github = githubRadar ?? GitHubRadar(client: GitHubClient()),
        _ownGithubRadar = githubRadar == null,
        _briefingStore = briefingStore ?? BriefingStore(),
        _aiEngine = aiEngine ?? AiEngine(),
        library = libraryService ?? LibraryService() {
    _articles = List<Article>.of(_repository.articles());
    _repos = List<Repo>.of(_repository.repos());
    _sources = List<FeedSource>.of(_repository.sources());
    _briefings = List<Briefing>.of(_repository.briefings());
    _index.addAll(_articles);
    _translationCache = TranslationCache();
    _translationCacheFile =
        TranslationCacheFile(defaultJsonStore('signalis-translations.json'));
  }

  final MutableSignalisRepository _repository;
  final RssEngine _rss;
  final LocalSnapshotStore _snapshots;
  final FullTextIndex _index = FullTextIndex();
  final SecureKeyStore _keys;
  final TranslationTransport _translationTransport;
  final GitHubRadar _github;
  final bool _ownGithubRadar;
  final BriefingStore _briefingStore;
  final AiEngine _aiEngine;
  final LibraryService library;
  final AiSummaryStore _summaryStore = AiSummaryStore();
  final Map<String, AiSummary> _aiSummaries = <String, AiSummary>{};
  final Set<String> _summarizing = <String>{};
  late final TranslationCache _translationCache;
  late final TranslationCacheFile _translationCacheFile;
  late final JsonFileStore _settingsStore;

  late final List<Article> _articles;
  late final List<Repo> _repos;
  late final List<FeedSource> _sources;
  late final List<Briefing> _briefings;

  final Set<String> _favoriteIds = <String>{};
  final Set<String> _readLaterIds = <String>{};
  final Set<String> _readIds = <String>{};

  final Map<String, BilingualDocument> _translations =
      <String, BilingualDocument>{};
  final Set<String> _translating = <String>{};
  final GithubFollowStore _followStore = GithubFollowStore();
  final Set<String> _followedRepoNames = <String>{};
  bool _githubLoading = false;
  String? _githubError;
  DateTime? _githubLoadedAt;
  TranslationSettings _translation = const TranslationSettings();
  Timer? _settingsSaveTimer;
  bool _settingsLoaded = false;
  AppLanguage _language = AppLanguage.zh;

  AppLanguage get language => _language;

  void setLanguage(AppLanguage value) {
    if (_language == value) {
      return;
    }
    _language = value;
    notifyListeners();
    _scheduleSettingsSave();
  }

  AppSection _section = AppSection.today;
  String _query = '';
  SignalCategory? _category;
  Briefing? _briefing;
  bool _scanning = false;
  double _scanProgress = 0;
  DateTime? _lastScanAt;
  DateTime? _lastCacheSaveAt;
  String? _lastSyncError;
  final SyncFailureLog _syncFailures = SyncFailureLog();
  String? _retryingSourceId;
  final TrayService tray = TrayService();
  bool _trayHiddenToTray = false;

  bool get trayHiddenToTray => _trayHiddenToTray;
  bool _disposed = false;

  AppSection get section => _section;
  String get query => _query;
  SignalCategory? get category => _category;
  bool get scanning => _scanning;
  double get scanProgress => _scanProgress;
  DateTime? get lastScanAt => _lastScanAt;
  DateTime? get lastCacheSaveAt => _lastCacheSaveAt;
  String? get lastSyncError => _lastSyncError;

  List<SyncFailure> get syncFailures => _syncFailures.entries;

  String? get retryingSourceId => _retryingSourceId;
  Briefing? get briefing => _briefing;
  bool get usingLiveData => _articles.any((Article article) => !article.isDemo);

  static const List<TranslationProviderInfo> translationProviders =
      <TranslationProviderInfo>[
    TranslationProviderInfo(
      id: 'mymemory',
      name: 'MyMemory（免费，无需密钥）',
      requiresKey: false,
    ),
    TranslationProviderInfo(
      id: 'google-free',
      name: 'Google 翻译（免费备用）',
      requiresKey: false,
    ),
    TranslationProviderInfo(
      id: 'libretranslate',
      name: 'LibreTranslate（自建/可配端点）',
      requiresKey: false,
      requiresEndpoint: true,
    ),
    TranslationProviderInfo(
      id: 'deepl',
      name: 'DeepL（需密钥）',
      requiresKey: true,
    ),
    TranslationProviderInfo(
      id: 'google-cloud',
      name: 'Google Cloud Translation（需密钥）',
      requiresKey: true,
    ),
    TranslationProviderInfo(
      id: 'openai',
      name: 'OpenAI 兼容接口',
      requiresKey: true,
      requiresEndpoint: true,
    ),
  ];

  TranslationSettings get translationSettings => _translation;

  BilingualDocument? translationFor(String articleId) =>
      _translations[articleId];

  bool isTranslating(String articleId) => _translating.contains(articleId);

  List<Article> get articles => List<Article>.unmodifiable(_articles);
  List<Repo> get repos => List<Repo>.unmodifiable(_repos);
  List<FeedSource> get sources => List<FeedSource>.unmodifiable(_sources);
  List<Briefing> get briefings => List<Briefing>.unmodifiable(_briefings);

  /// Full-text search results ordered by relevance.
  List<Article> search(String query) {
    final String normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return <Article>[];
    }
    final List<String> ids = _index.search(normalized, limit: 50);
    final Map<String, Article> byId = <String, Article>{
      for (final Article article in _articles) article.id: article,
    };
    final List<Article> results =
        ids.map((String id) => byId[id]).whereType<Article>().toList();
    if (results.isNotEmpty) {
      return results;
    }
    return _articles
        .where((Article article) =>
            article.title.toLowerCase().contains(normalized) ||
            article.summary.toLowerCase().contains(normalized))
        .toList();
  }

  List<Article> get filteredArticles {
    final String normalized = _query.trim().toLowerCase();
    if (normalized.isNotEmpty) {
      // Use the inverted index so long content/tags are searchable, then
      // apply the category filter.
      final Set<String> matched = _index.search(normalized, limit: 200).toSet();
      final List<Article> hits = _articles
          .where((Article article) =>
              matched.contains(article.id) &&
              (_category == null || article.category == _category))
          .toList();
      if (hits.isEmpty) {
        // Fall back to substring matching for very short queries.
        hits.addAll(_articles.where((Article article) {
          final bool matchesCategory =
              _category == null || article.category == _category;
          return matchesCategory &&
              (article.title.toLowerCase().contains(normalized) ||
                  article.summary.toLowerCase().contains(normalized) ||
                  article.tags.any(
                    (String tag) => tag.toLowerCase().contains(normalized),
                  ));
        }));
      }
      final Set<String> seen = <String>{};
      return hits.where((Article article) => seen.add(article.id)).toList();
    }
    final List<Article> result = _articles.where((Article article) {
      final bool matchesCategory =
          _category == null || article.category == _category;
      return matchesCategory;
    }).toList();
    result.sort(
      (Article a, Article b) => b.publishedAt.compareTo(a.publishedAt),
    );
    return result;
  }

  List<Article> topSignals([int limit = 4]) {
    final List<Article> sorted = List<Article>.of(_articles)
      ..sort((Article a, Article b) => b.confidence.compareTo(a.confidence));
    return sorted.take(limit).toList();
  }

  List<Article> momentumLeaders([int limit = 3]) {
    final List<Article> sorted = List<Article>.of(_articles)
      ..sort((Article a, Article b) => b.momentum.compareTo(a.momentum));
    return sorted.take(limit).toList();
  }

  List<Article> get favorites => _articles
      .where((Article article) => _favoriteIds.contains(article.id))
      .toList();

  List<Article> get readLater => _articles
      .where((Article article) => _readLaterIds.contains(article.id))
      .toList();

  List<Article> get readHistory => _articles
      .where((Article article) => _readIds.contains(article.id))
      .toList();

  int get highMomentumCount =>
      _articles.where((Article article) => article.momentum >= 0.5).length;

  int get onlineSourceCount => _sources
      .where((FeedSource source) => source.health == SourceHealth.online)
      .length;

  int get followedRepoCount =>
      _repos.where((Repo repo) => repo.followed).length;

  Article? articleById(String id) {
    for (final Article article in _articles) {
      if (article.id == id) {
        return article;
      }
    }
    return null;
  }

  FeedSource? sourceById(String id) {
    for (final FeedSource source in _sources) {
      if (source.id == id) {
        return source;
      }
    }
    return null;
  }

  List<Article> relatedArticles(Article article, [int limit = 3]) {
    return _articles
        .where(
          (Article candidate) =>
              candidate.id != article.id &&
              (candidate.category == article.category ||
                  candidate.tags.any(article.tags.contains)),
        )
        .take(limit)
        .toList();
  }

  Map<SignalCategory, int> get categoryCounts {
    final Map<SignalCategory, int> counts = <SignalCategory, int>{};
    for (final Article article in _articles) {
      counts.update(article.category, (int value) => value + 1,
          ifAbsent: () => 1);
    }
    return counts;
  }

  void selectSection(AppSection value) {
    if (_section == value) {
      return;
    }
    _section = value;
    notifyListeners();
  }

  void setQuery(String value) {
    if (_query == value) {
      return;
    }
    _query = value;
    notifyListeners();
  }

  void selectCategory(SignalCategory? value) {
    _category = _category == value ? null : value;
    notifyListeners();
  }

  bool isFavorite(String id) => _favoriteIds.contains(id);

  bool isReadLater(String id) => _readLaterIds.contains(id);

  bool isRead(String id) => _readIds.contains(id);

  void toggleFavorite(String id) {
    if (!_favoriteIds.remove(id)) {
      _favoriteIds.add(id);
    }
    library.setFavorite(id, _favoriteIds.contains(id));
    notifyListeners();
    _saveLibraryState();
  }

  void toggleReadLater(String id) {
    if (!_readLaterIds.remove(id)) {
      _readLaterIds.add(id);
    }
    library.setReadLater(id, _readLaterIds.contains(id));
    notifyListeners();
    _saveLibraryState();
  }

  /// Accrues time spent on an article (called by the reader page).
  void recordReading(
    String articleId, {
    required int readSeconds,
    double completion = 0,
  }) {
    final Article? article = articleById(articleId);
    library.recordReading(
      articleId: articleId,
      readSeconds: readSeconds,
      completion: completion,
      title: article?.title ?? '',
      sourceName: article?.sourceName ?? '',
    );
    _saveLibraryState();
  }

  int get totalReadSeconds => library.totalReadSeconds;

  int readSecondsToday() => library.readSecondsToday(AppClock.now());

  void markRead(String id) {
    if (_readIds.add(id)) {
      final Article? article = articleById(id);
      library.recordOpen(
        id,
        title: article?.title ?? '',
        sourceName: article?.sourceName ?? '',
      );
      notifyListeners();
      _saveLibraryState();
    }
  }

  /// Adds a subscription; returns false when the URL is invalid/duplicate.
  bool addSource({
    required String name,
    required String url,
    String category = '未分类',
    SourceKind kind = SourceKind.rss,
  }) {
    final String trimmed = url.trim();
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return false;
    }
    if (_sources.any((FeedSource source) => source.url == trimmed)) {
      return false;
    }
    final FeedSource source = FeedSource(
      id: 'src-${stableHash(trimmed).toRadixString(16)}',
      name: name.trim().isEmpty ? uri.host : name.trim(),
      url: trimmed,
      kind: kind,
      category: category,
      enabled: true,
      health: SourceHealth.online,
      lastFetchedAt: null,
      articlesToday: 0,
    );
    _sources.add(source);
    _repository.addSource(source);
    notifyListeners();
    _saveFeedSources();
    return true;
  }

  void removeSource(String id) {
    _sources.removeWhere((FeedSource source) => source.id == id);
    _articles.removeWhere((Article article) => article.sourceId == id);
    _repository.removeSource(id);
    notifyListeners();
    _saveFeedSources();
    _saveLibraryState();
  }

  /// Imports OPML; returns how many sources were added.
  int importOpml(String xml) {
    final List<FeedSource> parsed = const OpmlService().parse(xml);
    int added = 0;
    for (final FeedSource source in parsed) {
      if (addSource(
        name: source.name,
        url: source.url,
        category: source.category,
        kind: source.kind,
      )) {
        added++;
      }
    }
    return added;
  }

  String exportOpml() => const OpmlService().export(_sources);

  Future<void> _loadFeedSources() async {
    if (!AppPaths.isDurable) {
      return;
    }
    try {
      final List<FeedSource> stored = await LocalSourceStore().load();
      if (stored.isEmpty) {
        return;
      }
      _sources
        ..clear()
        ..addAll(stored);
      for (final FeedSource source in stored) {
        _repository.addSource(source);
      }
      notifyListeners();
    } catch (_) {
      // Fall back to bundled sources.
    }
  }

  Future<void> _saveFeedSources() async {
    if (!AppPaths.isDurable) {
      return;
    }
    try {
      await LocalSourceStore().save(_sources);
    } catch (_) {
      // Best-effort.
    }
  }

  void toggleSource(String id) {
    final int index =
        _sources.indexWhere((FeedSource source) => source.id == id);
    if (index < 0) {
      return;
    }
    final FeedSource source = _sources[index];
    final bool enabled = !source.enabled;
    final FeedSource updated = source.copyWith(
      enabled: enabled,
      health: enabled ? SourceHealth.online : SourceHealth.disabled,
      error: enabled ? null : source.error,
    );
    _sources[index] = updated;
    _repository.replaceSource(updated);
    notifyListeners();
    _saveFeedSources();
  }

  void toggleFollow(String repoId) {
    final int index = _repos.indexWhere((Repo repo) => repo.id == repoId);
    if (index < 0) {
      return;
    }
    final Repo repo = _repos[index];
    final bool followed = !repo.followed;
    _repos[index] = repo.copyWith(followed: followed);
    if (followed) {
      _followedRepoNames.add(repo.fullName);
    } else {
      _followedRepoNames.remove(repo.fullName);
    }
    notifyListeners();
    _followStore.save(_followedRepoNames);
  }

  Future<void> loadFollows() async {
    final Set<String> stored = await _followStore.load();
    if (stored.isEmpty) {
      return;
    }
    _followedRepoNames
      ..clear()
      ..addAll(stored);
    for (int i = 0; i < _repos.length; i++) {
      if (stored.contains(_repos[i].fullName)) {
        _repos[i] = _repos[i].copyWith(followed: true);
      }
    }
    notifyListeners();
  }

  bool get githubLoading => _githubLoading;
  String? get githubError => _githubError;
  DateTime? get githubLoadedAt => _githubLoadedAt;
  StarSnapshotStore get starSnapshots => _github.snapshots;

  Future<void> refreshGitHub({String? language}) async {
    if (_githubLoading) {
      return;
    }
    _githubLoading = true;
    _githubError = null;
    notifyListeners();
    final String? token = await _keys.read('github.token');
    final GitHubRadar radar = token == null || token.isEmpty
        ? _github
        : GitHubRadar(
            client: GitHubClient(token: token),
            snapshots: _github.snapshots,
          );
    final RadarResult result = await radar.load(language: language);
    if (result.succeeded && _followedRepoNames.isNotEmpty) {
      // Best-effort re-fetch of followed repos that did not appear in the
      // trending/fresh lists; capped to keep anonymous rate limits safe.
      try {
        final List<String> missing = _followedRepoNames
            .where((String name) =>
                !result.trending.any((Repo r) => r.fullName == name) &&
                !result.fresh.any((Repo r) => r.fullName == name))
            .take(8)
            .toList();
        final List<Repo> fetched = await _github.client.followedRepos(missing);
        _github.snapshots.record(fetched);
      } catch (_) {
        // Followed repos are best-effort; trending results already recorded.
      }
    }
    _githubLoading = false;
    _githubLoadedAt = AppClock.now();
    if (!result.succeeded) {
      _githubError = result.error;
      notifyListeners();
      return;
    }
    final Set<String> followedNames = <String>{
      ..._followedRepoNames,
      ..._repos.where((Repo repo) => repo.followed).map((Repo r) => r.fullName),
    };
    final Map<String, Repo> merged = <String, Repo>{
      for (final Repo repo in _repos) repo.id: repo,
    };
    for (final Repo repo in <Repo>[...result.trending, ...result.fresh]) {
      merged[repo.id] =
          repo.copyWith(followed: followedNames.contains(repo.fullName));
    }
    _repos
      ..clear()
      ..addAll(merged.values.toList()
        ..sort((Repo a, Repo b) {
          final int byGrowth = b.growthPercent.compareTo(a.growthPercent);
          return byGrowth != 0
              ? byGrowth
              : b.starsPerDay.compareTo(a.starsPerDay);
        }));
    notifyListeners();
  }

  Future<void> saveGitHubToken(String token) async {
    await _keys.write('github.token', token);
    notifyListeners();
    _scheduleSettingsSave();
  }

  Future<String?> loadGitHubToken() => _keys.read('github.token');

  // ---------------------------------------------------------------- translation

  void setTranslationTarget(String language) {
    _translation = _translation.copyWith(targetLanguage: language);
    notifyListeners();
  }

  void setTranslationProvider(String providerId) {
    _translation = _translation.copyWith(providerId: providerId);
    notifyListeners();
    _scheduleSettingsSave();
  }

  void setTranslationEndpoint(String endpoint) {
    _translation = _translation.copyWith(endpoint: endpoint);
    notifyListeners();
    _scheduleSettingsSave();
  }

  Future<void> saveTranslationSecret(String providerId, String value) async {
    await _keys.write('translate.$providerId', value);
    _translation = _translation.copyWith(configured: true);
    notifyListeners();
    _scheduleSettingsSave();
  }

  Future<void> loadTranslationCache() async {
    if (!AppPaths.isDurable) {
      return;
    }
    try {
      await _translationCacheFile.load(_translationCache);
    } catch (_) {
      // Optional cache; ignore unreadable files.
    }
  }

  TranslationProvider _buildProvider(String providerId, String secret) {
    switch (providerId) {
      case 'google-free':
        return GoogleTranslateFreeProvider(transport: _translationTransport);
      case 'libretranslate':
        return LibreTranslateProvider(
          transport: _translationTransport,
          endpoint: _translation.endpoint.isEmpty
              ? 'https://libretranslate.com'
              : _translation.endpoint,
        );
      case 'deepl':
        return DeepLProvider(
          transport: _translationTransport,
          apiKey: secret,
          useFreeEndpoint: !secret.endsWith(':fx'),
        );
      case 'google-cloud':
        return GoogleCloudTranslateProvider(
          transport: _translationTransport,
          apiKey: secret,
        );
      case 'openai':
        return OpenAiCompatibleProvider(
          transport: _translationTransport,
          baseUrl: _translation.endpoint.isEmpty
              ? 'https://api.openai.com/v1'
              : _translation.endpoint,
          apiKey: secret,
        );
      case 'mymemory':
      default:
        return MyMemoryProvider(transport: _translationTransport);
    }
  }

  Future<BilingualDocument> translateArticle(String articleId) async {
    final Article? article = articleById(articleId);
    if (article == null) {
      throw StateError('article not found');
    }
    final BilingualDocument? existing = _translations[articleId];
    if (existing != null && existing.error == null && !existing.missingKey) {
      return existing;
    }
    if (_translating.contains(articleId)) {
      return existing ?? _emptyDocument(article);
    }
    _translating.add(articleId);
    notifyListeners();
    final String providerId = _translation.providerId;
    final String? secret = await _keys.read('translate.$providerId');
    final bool requiresKey = providerId == 'openai' ||
        providerId == 'deepl' ||
        providerId == 'google-cloud';
    final bool credentialsMissing =
        requiresKey && (secret == null || secret.isEmpty);
    final TranslationProvider provider =
        _buildProvider(providerId, secret ?? '');
    final TranslationEngine engine = TranslationEngine(
      provider: provider,
      cache: _translationCache,
    )..hasCredentials = !credentialsMissing;
    try {
      BilingualDocument document = await engine.translateArticle(
        text: article.content,
        targetLanguage: _translation.targetLanguage,
        sourceLanguage: article.language,
      );
      if (credentialsMissing) {
        document = BilingualDocument(
          sourceLanguage: document.sourceLanguage,
          targetLanguage: document.targetLanguage,
          segments: document.segments,
          fromCache: document.fromCache,
          missingKey: true,
          error: '缺少 ${provider.info.name} 的密钥，请先在设置中配置',
        );
      }
      _translations[articleId] = document;
      _translation = _translation.copyWith(
        lastError: document.error,
        clearError: document.error == null,
        configured: !credentialsMissing,
      );
      if (AppPaths.isDurable && document.error == null) {
        try {
          await _translationCacheFile.save(_translationCache);
        } catch (_) {
          // Best-effort persistence.
        }
      }
      return document;
    } finally {
      _translating.remove(articleId);
      notifyListeners();
    }
  }

  BilingualDocument _emptyDocument(Article article) {
    return BilingualDocument(
      sourceLanguage: article.language,
      targetLanguage: _translation.targetLanguage,
      segments: const <BilingualSegment>[],
      fromCache: 0,
      missingKey: false,
    );
  }

  // ------------------------------------------------------------------- sync

  /// Loads an offline snapshot written by a previous sync.
  Future<void> loadLocalSnapshot() async {
    await loadTranslationCache();
    await _loadFeedSources();
    if (!AppPaths.isDurable) {
      return;
    }
    final LocalSnapshot? snapshot = await _snapshots.load();
    if (snapshot == null || snapshot.articles.isEmpty) {
      return;
    }
    final Set<String> incomingSourceIds =
        snapshot.sources.map((FeedSource source) => source.id).toSet();
    _articles.removeWhere(
      (Article article) =>
          article.isDemo || incomingSourceIds.contains(article.sourceId),
    );
    _articles.addAll(snapshot.articles);
    for (final FeedSource source in snapshot.sources) {
      final int index =
          _sources.indexWhere((FeedSource item) => item.id == source.id);
      if (index >= 0) {
        _sources[index] = source;
      }
    }
    _index.addAll(_articles);
    _lastCacheSaveAt = snapshot.savedAt;
    notifyListeners();
  }

  /// Fetches every enabled RSS/Atom source sequentially, merges new articles,
  /// updates source health and persists a snapshot.
  Future<void> syncSources() async {
    if (_scanning) {
      return;
    }
    _scanning = true;
    _scanProgress = 0;
    _lastSyncError = null;
    notifyListeners();

    final List<FeedSource> targets =
        _sources.where((FeedSource source) => source.enabled).toList();
    if (targets.isEmpty) {
      _scanning = false;
      _scanProgress = 0;
      notifyListeners();
      return;
    }

    int completed = 0;
    int added = 0;
    for (final FeedSource source in targets) {
      if (_disposed) {
        return;
      }
      final FeedSyncResult result = await _rss.sync(
        source: source,
        existing: _articles,
      );
      completed++;
      _scanProgress = completed / targets.length;
      if (result.succeeded) {
        if (result.articles.isNotEmpty) {
          _articles.addAll(result.articles);
          _index.addAll(result.articles);
          added += result.articles.length;
          _repository.addArticles(result.articles);
          _articles.removeWhere(
            (Article article) =>
                article.isDemo && article.sourceId == source.id,
          );
        }
        _syncFailures.clear(source.id);
        _updateSource(
          source.copyWith(
            health: SourceHealth.online,
            lastFetchedAt: AppClock.now(),
            articlesToday: result.articles.length,
            error: null,
            etag: result.etag,
            lastModified: result.lastModified,
            clearValidators: !result.newValidators,
          ),
        );
      } else if (result.error == null) {
        // 304 Not Modified: the feed is healthy and unchanged.
        _updateSource(
          source.copyWith(
            health: SourceHealth.online,
            lastFetchedAt: AppClock.now(),
            error: null,
          ),
        );
      } else {
        _updateSource(
          source.copyWith(
            health: SourceHealth.offline,
            lastFetchedAt: AppClock.now(),
            error: result.error,
            clearValidators: true,
          ),
        );
        _lastSyncError = '${source.name}: ${result.error}';
        _syncFailures.record(
          source.id,
          source.name,
          Sensitive.safe(result.error ?? ''),
          AppClock.now(),
        );
      }
      notifyListeners();
    }

    _lastScanAt = AppClock.now();
    _scanning = false;
    _scanProgress = 1;
    if (added > 0) {
      _articles.sort(
        (Article a, Article b) => b.publishedAt.compareTo(a.publishedAt),
      );
    }
    notifyListeners();

    if (AppPaths.isDurable) {
      try {
        await _snapshots.save(articles: _articles, sources: _sources);
        _lastCacheSaveAt = AppClock.now();
        notifyListeners();
      } catch (error) {
        _lastSyncError = 'cache save failed: $error';
        notifyListeners();
      }
    }
    await _saveSyncFailures();
  }

  /// Re-syncs one source (used by the failures panel).
  Future<bool> retrySource(String sourceId) async {
    final FeedSource? source = sourceById(sourceId);
    if (source == null || _scanning) {
      return false;
    }
    _retryingSourceId = sourceId;
    _syncFailures.noteRetry(sourceId, AppClock.now());
    notifyListeners();
    final FeedSyncResult result = await _rss.sync(
      source: source,
      existing: _articles,
    );
    _retryingSourceId = null;
    if (result.succeeded) {
      if (result.articles.isNotEmpty) {
        _articles.addAll(result.articles);
        _index.addAll(result.articles);
        _repository.addArticles(result.articles);
        _articles.sort(
          (Article a, Article b) => b.publishedAt.compareTo(a.publishedAt),
        );
      }
      _syncFailures.clear(sourceId);
      _updateSource(
        source.copyWith(
          health: SourceHealth.online,
          lastFetchedAt: AppClock.now(),
          articlesToday: result.articles.length,
          error: null,
          etag: result.etag,
          lastModified: result.lastModified,
        ),
      );
      if (_syncFailures.isEmpty) {
        _lastSyncError = null;
      }
      notifyListeners();
      await _saveFeedSources();
      return true;
    }
    _syncFailures.record(
      sourceId,
      source.name,
      Sensitive.safe(result.error ?? ''),
      AppClock.now(),
    );
    notifyListeners();
    return false;
  }

  void clearSyncFailures() {
    _syncFailures.clearAll();
    _lastSyncError = null;
    notifyListeners();
  }

  Future<void> loadSyncFailures() async {
    if (!AppPaths.isDurable) {
      return;
    }
    try {
      final Map<String, dynamic> data =
          await defaultJsonStore('signalis-sync-failures.json').read();
      if (data.isNotEmpty) {
        _syncFailures.loadJson(data);
        notifyListeners();
      }
    } catch (_) {
      // Optional history.
    }
  }

  Future<void> _saveSyncFailures() async {
    if (!AppPaths.isDurable) {
      return;
    }
    try {
      await defaultJsonStore('signalis-sync-failures.json')
          .write(_syncFailures.toJson());
    } catch (_) {
      // Best-effort.
    }
  }

  void _updateSource(FeedSource updated) {
    final int index =
        _sources.indexWhere((FeedSource source) => source.id == updated.id);
    if (index >= 0) {
      _sources[index] = updated;
      _repository.replaceSource(updated);
    }
  }

  String get aiProviderName => _briefingStore.aiProvider.info.name;

  /// Cost guard telemetry surfaced in Settings.
  int get aiCallsToday => _aiEngine.callsToday;
  int get aiDailyLimit => AiEngine.dailyCallLimit;
  int get aiSkippedForBudget => _aiEngine.skippedForBudget;

  /// Configures the AI provider from the saved key/endpoint; falls back to the
  /// extractive provider when nothing is configured.
  Future<void> configureAiProvider() async {
    final String? key = await _keys.read('ai.key');
    if (key == null || key.isEmpty) {
      _briefingStore.aiProvider = const ExtractiveAiProvider();
      notifyListeners();
      return;
    }
    _briefingStore.aiProvider = OpenAiCompatibleAiProvider(
      transport: _translationTransport,
      baseUrl: _translation.endpoint.isEmpty
          ? 'https://api.openai.com/v1'
          : _translation.endpoint,
      apiKey: key,
    );
    notifyListeners();
  }

  // -------------------------------------------------------------- library

  Set<String> tagsFor(String articleId) => library.tagsFor(articleId);

  Set<String> get allTags => library.allTags;

  List<ReadingRecord> get readingRecords => library.records;

  List<Topic> get topics => library.topics;

  void addTag(String articleId, String tag) {
    library.addTag(articleId, tag);
    notifyListeners();
  }

  void removeTag(String articleId, String tag) {
    library.removeTag(articleId, tag);
    notifyListeners();
  }

  List<Article> get tagFiltered => library.filterByTags(_articles, _activeTags);

  Set<String> _activeTags = <String>{};

  Set<String> get activeTags => Set<String>.unmodifiable(_activeTags);

  void toggleTagFilter(String tag) {
    if (!_activeTags.remove(tag)) {
      _activeTags.add(tag);
    }
    notifyListeners();
  }

  void clearTagFilters() {
    _activeTags.clear();
    notifyListeners();
  }

  /// Mirrors the window's normalised state on Windows so the runner can keep
  /// the taskbar entry when appropriate.
  Future<void> setWindowMinimised(bool minimised) async {
    if (minimised && tray.isAvailable) {
      await hideToTray();
    }
  }

  // ---------------------------------------------------------------- tray

  /// Routes native tray clicks to the right app action.
  void handleTrayEvent(TrayEvent event) {
    switch (event) {
      case TrayEvent.show:
        _trayHiddenToTray = false;
        notifyListeners();
      case TrayEvent.briefing:
        _trayHiddenToTray = false;
        selectSection(AppSection.briefing);
      case TrayEvent.sync:
        syncSources();
      case TrayEvent.dataDir:
        _trayHiddenToTray = false;
        selectSection(AppSection.settings);
      case TrayEvent.quit:
        tray.quit();
    }
  }

  /// Called when the window is minimised; hides it to the tray instead of the
  /// taskbar.
  Future<void> hideToTray() async {
    _trayHiddenToTray = true;
    notifyListeners();
    await tray.hide();
  }

  Future<void> restoreFromTray() async {
    _trayHiddenToTray = false;
    notifyListeners();
    await tray.show();
  }

  /// Keeps the tray tooltip in sync with a short app summary.
  Future<void> updateTrayTooltip(String text) => tray.setTooltip(text);

  // ------------------------------------------------------------- backup

  BackupService get _backup => BackupService();

  /// Writes a full-app backup (all persisted stores, no secrets).
  Future<String> exportFullBackup() async {
    // Flush in-memory state first so the file on disk is current.
    await flushAll();
    await _saveFeedSources();
    await _saveSyncFailures();
    return _backup.exportToFile();
  }

  /// Restores from a backup file's contents; returns restored file count or
  /// null when the payload is invalid.
  Future<int?> importFullBackup(String text) async {
    final List<BackupEntry>? entries = _backup.parse(text);
    if (entries == null) {
      return null;
    }
    final int restored = await _backup.restore(entries);
    await refreshFromDisk();
    return restored;
  }

  /// Re-reads every persisted store after a restore.
  Future<void> refreshFromDisk() async {
    await loadSettings();
    await loadBriefings();
    await loadFollows();
    await loadAiSummaries();
    await loadLibraryState();
    await loadSyncFailures();
    await loadTranslationCache();
    notifyListeners();
  }

  /// Exports library state (favourites, read-later, tags, topics, history)
  /// as a human-readable backup file; returns the path.
  Future<String> exportLibrary() async {
    library.setFavoriteAll(_favoriteIds);
    library.setReadLaterAll(_readLaterIds);
    final Directory dir = Directory('${AppPaths.dataDirectory.path}/exports');
    await dir.create(recursive: true);
    final File file = File(
      '${dir.path}/signalis-library-${DateTime.now().millisecondsSinceEpoch}.json',
    );
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
        'app': 'SIGNALIS',
        'version': 1,
        'exportedAt': AppClock.now().toIso8601String(),
        'library': library.toJson(),
      }),
      flush: true,
    );
    return file.path;
  }

  /// Imports a library backup produced by [exportLibrary]. Returns false when
  /// the payload is not a valid SIGNALIS library file.
  Future<bool> importLibrary(String jsonText) async {
    Object? decoded;
    try {
      decoded = const JsonDecoder().convert(jsonText);
    } on FormatException {
      return false;
    }
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'SIGNALIS') {
      return false;
    }
    final Object? payload = decoded['library'];
    final Map<String, dynamic> data =
        payload is Map<String, dynamic> ? payload : decoded;
    library.loadJson(data);
    _favoriteIds
      ..clear()
      ..addAll(library.favoriteIds);
    _readLaterIds
      ..clear()
      ..addAll(library.readLaterIds);
    notifyListeners();
    await _saveLibraryState();
    return true;
  }

  Topic createTopic(String name, Iterable<String> articleIds) {
    final Topic topic = library.createTopic(name, articleIds);
    notifyListeners();
    return topic;
  }

  void removeTopic(String topicId) {
    library.removeTopic(topicId);
    notifyListeners();
  }

  Future<void> loadLibraryState() async {
    if (!AppPaths.isDurable) {
      return;
    }
    try {
      final Map<String, dynamic> data =
          await defaultJsonStore('signalis-library.json').read();
      if (data.isNotEmpty) {
        library.loadJson(data);
        _favoriteIds
          ..clear()
          ..addAll(library.favoriteIds);
        _readLaterIds
          ..clear()
          ..addAll(library.readLaterIds);
      }
    } catch (_) {
      // Library state is optional.
    }
  }

  bool _librarySavePending = false;
  bool _librarySaveRunning = false;

  /// Coalesces rapid state changes: at most one write in flight, and always
  /// serialise the latest state when the write actually runs.
  Future<void> _saveLibraryState() {
    _librarySavePending = true;
    if (_librarySaveRunning) {
      return Future<void>.value();
    }
    return _drainLibrarySaves();
  }

  Future<void> _drainLibrarySaves() async {
    _librarySaveRunning = true;
    try {
      while (_librarySavePending) {
        _librarySavePending = false;
        if (!AppPaths.isDurable) {
          break;
        }
        library.setFavoriteAll(_favoriteIds);
        library.setReadLaterAll(_readLaterIds);
        try {
          await defaultJsonStore('signalis-library.json')
              .write(library.toJson());
        } catch (_) {
          // Best-effort.
        }
      }
    } finally {
      _librarySaveRunning = false;
    }
  }

  // ------------------------------------------------------------------- AI

  AiEngine get aiEngine => _aiEngine;

  AiSummary? aiSummaryFor(String articleId) => _aiSummaries[articleId];

  bool isSummarizing(String articleId) => _summarizing.contains(articleId);

  Future<AiSummary> summarizeArticle(String articleId) async {
    final Article? article = articleById(articleId);
    if (article == null) {
      throw StateError('article not found');
    }
    final AiSummary? existing = _aiSummaries[articleId];
    if (existing != null || _summarizing.contains(articleId)) {
      return existing ??
          AiSummary(
            articleId: articleId,
            summary: '正在生成摘要…',
            provider: _aiEngine.provider.info.name,
            fromCache: false,
          );
    }
    _summarizing.add(articleId);
    notifyListeners();
    try {
      final AiSummary summary = await _aiEngine.summarize(article);
      _aiSummaries[articleId] = summary;
      _summaryStore.save(_aiSummaries);
      return summary;
    } finally {
      _summarizing.remove(articleId);
      notifyListeners();
    }
  }

  /// Loads persisted preferences (provider, target language, endpoints).
  Future<void> loadSettings() async {
    final Map<String, dynamic> data = await _settingsStore.read();
    if (data.isEmpty) {
      _settingsLoaded = true;
      return;
    }
    final Object? language = data['language'];
    if (language is String) {
      _language = AppLanguage.values.firstWhere(
        (AppLanguage value) => value.name == language,
        orElse: () => AppLanguage.zh,
      );
    }
    final Object? translation = data['translation'];
    if (translation is Map<String, dynamic>) {
      _translation = _translation.copyWith(
        providerId: translation['providerId'] as String?,
        targetLanguage: translation['targetLanguage'] as String?,
        endpoint: translation['endpoint'] as String?,
        autoTranslate: translation['autoTranslate'] as bool?,
      );
    }
    _settingsLoaded = true;
    notifyListeners();
  }

  /// Debounced write: rapid toggles coalesce into one final save that
  /// always serialises the latest state.
  void _scheduleSettingsSave() {
    if (!_settingsLoaded) {
      return;
    }
    _settingsSaveTimer?.cancel();
    _settingsSaveTimer = Timer(const Duration(milliseconds: 300), () {
      if (_disposed) {
        return;
      }
      try {
        _settingsStore.write(<String, dynamic>{
          'version': 1,
          'language': _language.name,
          'translation': <String, dynamic>{
            'providerId': _translation.providerId,
            'targetLanguage': _translation.targetLanguage,
            'endpoint': _translation.endpoint,
            'autoTranslate': _translation.autoTranslate,
          },
        });
      } catch (_) {
        // Best-effort persistence.
      }
    });
  }

  Future<void> loadAiSummaries() async {
    final Map<String, AiSummary> stored = await _summaryStore.load();
    if (stored.isEmpty) {
      return;
    }
    _aiSummaries
      ..clear()
      ..addAll(stored);
    notifyListeners();
  }

  List<EventCluster> get eventClusters => _aiEngine.clusterEvents(_articles);

  List<CategoryTrend> get categoryTrends => _aiEngine.analyzeTrends(_articles);

  List<Recommendation> get recommendations => _aiEngine.recommend(
        _articles,
        readIds: _readIds,
        favoriteIds: _favoriteIds,
      );

  // ------------------------------------------------------------- briefing

  Future<void> loadBriefings() async {
    await _briefingStore.load();
    _briefing = _briefingStore.latest;
    notifyListeners();
  }

  Future<void> flushBriefings() => _briefingStore.flush();

  /// #1: state persisted by the store, including AI-side caches, on shutdown.
  Future<void> flushAll() async {
    await flushBriefings();
    await _saveLibraryState();
  }

  List<Briefing> get allBriefings => _briefingStore.briefings;

  Briefing? get latestBriefing => _briefingStore.latest;

  Future<Briefing> generateBriefing() async {
    final Briefing briefing = _briefingStore.generateRule(
      articles: _articles,
      date: AppClock.now(),
    );
    _briefing = briefing;
    notifyListeners();
    return briefing;
  }

  Future<Briefing> generateAiBriefing() async {
    final Briefing briefing = await _briefingStore.generateAi(
      articles: _articles,
      date: AppClock.now(),
    );
    _briefing = briefing;
    notifyListeners();
    return briefing;
  }

  void updateBriefingMarkdown(String id, String markdown) {
    _briefing = _briefingStore.updateMarkdown(id, markdown);
    notifyListeners();
  }

  void publishBriefing(String id) {
    _briefing = _briefingStore.setStatus(id, BriefingStatus.published);
    notifyListeners();
  }

  void archiveBriefing(String id) {
    _briefing = _briefingStore.setStatus(id, BriefingStatus.archived);
    notifyListeners();
  }

  void deleteBriefing(String id) {
    _briefingStore.remove(id);
    _briefing = _briefingStore.latest;
    notifyListeners();
  }

  void appendArticleToBriefing(String id, Article article) {
    _briefingStore.appendArticle(id, article);
    _briefing = _briefingStore.latest;
    notifyListeners();
  }

  Future<String> exportBriefing(Briefing briefing, ExportFormat format) =>
      _briefingStore.export(briefing, format);

  Future<void> saveAiSecret(String value) async {
    await _keys.write('ai.key', value);
    notifyListeners();
  }

  Future<String?> loadAiSecret() => _keys.read('ai.key');

  @override
  void dispose() {
    _disposed = true;
    _settingsSaveTimer?.cancel();
    _rss.close();
    if (_ownGithubRadar) {
      // GitHubClient shares the injectable fetcher; nothing to close for the
      // default FetchClient because it is process-scoped.
    }
    super.dispose();
  }
}
