import '../../models/article.dart';
import '../../models/feed_source.dart';
import 'json_file_store.dart';

/// Persists article/source snapshots so the app works offline.
class LocalSnapshotStore {
  LocalSnapshotStore({JsonFileStore? store})
      : _store = store ?? defaultJsonStore('signalis-cache.json');

  static const int _version = 1;
  final JsonFileStore _store;

  Future<LocalSnapshot?> load() async {
    final Map<String, dynamic> data = await _store.read();
    if (data.isEmpty || data['version'] != _version) {
      return null;
    }
    try {
      final List<Article> articles = (data['articles'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(articleFromJson)
          .toList();
      final List<FeedSource> sources = (data['sources'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(sourceFromJson)
          .toList();
      return LocalSnapshot(
        articles: articles,
        sources: sources,
        savedAt: DateTime.tryParse(data['savedAt'] as String? ?? '') ??
            DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save({
    required Iterable<Article> articles,
    required Iterable<FeedSource> sources,
  }) async {
    await _store.write(<String, dynamic>{
      'version': _version,
      'savedAt': DateTime.now().toIso8601String(),
      'articles': articles.map(articleToJson).toList(),
      'sources': sources.map(sourceToJson).toList(),
    });
  }
}

class LocalSnapshot {
  const LocalSnapshot({
    required this.articles,
    required this.sources,
    required this.savedAt,
  });

  final List<Article> articles;
  final List<FeedSource> sources;
  final DateTime savedAt;
}

Map<String, dynamic> articleToJson(Article article) => <String, dynamic>{
      'id': article.id,
      'sourceId': article.sourceId,
      'sourceName': article.sourceName,
      'title': article.title,
      'summary': article.summary,
      'content': article.content,
      'author': article.author,
      'publishedAt': article.publishedAt.toIso8601String(),
      'category': article.category.name,
      'tags': article.tags,
      'confidence': article.confidence,
      'momentum': article.momentum,
      'language': article.language,
      'titleFingerprint': article.titleFingerprint,
      'url': article.url,
      'isDemo': article.isDemo,
    };

Article articleFromJson(Map<String, dynamic> json) => Article(
      id: json['id'] as String,
      sourceId: json['sourceId'] as String? ?? '',
      sourceName: json['sourceName'] as String? ?? '',
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      content: json['content'] as String? ?? '',
      author: json['author'] as String? ?? '',
      publishedAt: DateTime.tryParse(json['publishedAt'] as String? ?? '') ??
          DateTime.now(),
      category: SignalCategory.values.firstWhere(
        (SignalCategory value) => value.name == json['category'],
        orElse: () => SignalCategory.other,
      ),
      tags: (json['tags'] as List<dynamic>? ?? []).whereType<String>().toList(),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.5,
      momentum: (json['momentum'] as num?)?.toDouble() ?? 0,
      language: json['language'] as String? ?? 'zh',
      titleFingerprint: json['titleFingerprint'] as String? ?? '',
      url: json['url'] as String? ?? '',
      isDemo: json['isDemo'] as bool? ?? false,
    );

Map<String, dynamic> sourceToJson(FeedSource source) => <String, dynamic>{
      'id': source.id,
      'name': source.name,
      'url': source.url,
      'kind': source.kind.name,
      'category': source.category,
      'enabled': source.enabled,
      'health': source.health.name,
      'lastFetchedAt': source.lastFetchedAt?.toIso8601String(),
      'articlesToday': source.articlesToday,
      'error': source.error,
      'etag': source.etag,
      'lastModified': source.lastModified,
    };

FeedSource sourceFromJson(Map<String, dynamic> json) => FeedSource(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      url: json['url'] as String? ?? '',
      kind: SourceKind.values.firstWhere(
        (SourceKind value) => value.name == json['kind'],
        orElse: () => SourceKind.rss,
      ),
      category: json['category'] as String? ?? '其他',
      enabled: json['enabled'] as bool? ?? true,
      health: SourceHealth.values.firstWhere(
        (SourceHealth value) => value.name == json['health'],
        orElse: () => SourceHealth.online,
      ),
      lastFetchedAt: DateTime.tryParse(json['lastFetchedAt'] as String? ?? ''),
      articlesToday: (json['articlesToday'] as num?)?.toInt() ?? 0,
      error: json['error'] as String?,
      etag: json['etag'] as String?,
      lastModified: json['lastModified'] as String?,
    );
