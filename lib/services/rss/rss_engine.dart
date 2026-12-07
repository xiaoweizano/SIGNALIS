import '../../models/article.dart';
import '../../models/feed_source.dart';
import '../net/fetch_client.dart';
import 'article_extractor.dart';
import 'classifier.dart';
import 'deduplicator.dart';
import 'feed_parser.dart';

/// Orchestrates one feed sync: conditional GET → parse → extract → classify →
/// deduplicate. Returns new articles and the updated source metadata.
class RssEngine {
  RssEngine({
    HttpFetcher? client,
    FeedParser parser = const FeedParser(),
    ArticleExtractor extractor = const ArticleExtractor(),
    RuleClassifier classifier = const RuleClassifier(),
    Deduplicator deduplicator = const Deduplicator(),
  })  : _client = client ?? FetchClient(),
        _parser = parser,
        _extractor = extractor,
        _classifier = classifier,
        _deduplicator = deduplicator;

  final HttpFetcher _client;
  final FeedParser _parser;
  final ArticleExtractor _extractor;
  final RuleClassifier _classifier;
  final Deduplicator _deduplicator;

  void close() {
    final HttpFetcher client = _client;
    if (client is FetchClient) {
      client.close();
    }
  }

  Future<FeedSyncResult> sync({
    required FeedSource source,
    required List<Article> existing,
    String? etag,
    String? lastModified,
    bool fetchFullText = true,
    int maxItems = 40,
  }) async {
    // Prefer validators stored on the source over explicitly passed ones so
    // incremental sync works across restarts.
    final String effectiveEtag = source.etag ?? etag ?? '';
    final String effectiveLastModified = source.lastModified ?? '';
    final DateTime started = DateTime.now();
    try {
      final FetchResult response = await _client.get(
        Uri.parse(source.url),
        etag: effectiveEtag.isEmpty ? null : effectiveEtag,
        lastModified:
            effectiveLastModified.isEmpty ? null : effectiveLastModified,
      );
      if (response.notModified) {
        return FeedSyncResult.notModifiedResult(
          source: source,
          startedAt: started,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return FeedSyncResult.failure(
          source: source,
          startedAt: started,
          error: 'HTTP ${response.statusCode}',
        );
      }

      final ParsedFeed feed = _parser.parse(response.body);
      final List<Article> existingInSource = existing
          .where((Article article) => article.sourceId == source.id)
          .toList();
      final List<Article> accepted = <Article>[];
      final List<String> usedCanonicals = existingInSource
          .map((Article article) => _deduplicator.canonicalUrl(article.id))
          .toList();

      int skipped = 0;
      for (final ParsedFeedItem item in feed.items.take(maxItems)) {
        final String canonical = _deduplicator.canonicalUrl(item.link);
        final bool duplicate = existingInSource.any((Article article) =>
            article.id == item.guid ||
            article.id == canonical ||
            _deduplicator.isDuplicate(
              canonicalA: canonical,
              canonicalB: _deduplicator.canonicalUrl(article.id),
              titleA: item.title,
              titleB: article.title,
            ) ||
            accepted.any((Article acceptedArticle) =>
                acceptedArticle.titleFingerprint ==
                _deduplicator.titleFingerprint(item.title)));
        if (duplicate) {
          skipped++;
          usedCanonicals.add(canonical);
          continue;
        }

        String content = item.content;
        if (fetchFullText && content.length < 600 && item.link.isNotEmpty) {
          content = await _fetchBody(item.link) ?? content;
        }
        final String plain =
            content.contains('<') ? _extractor.extract(content) : content;
        final SignalCategory category = _classifier.classify(
          title: item.title,
          body: plain,
          tags: item.categories,
          sourceName: source.name,
        );
        accepted.add(
          Article(
            id: canonical.isEmpty ? item.guid : canonical,
            sourceId: source.id,
            sourceName: source.name,
            title: item.title,
            summary:
                item.summary.isEmpty ? _firstSentence(plain) : item.summary,
            content: plain,
            author: item.author.isEmpty ? source.name : item.author,
            publishedAt: item.publishedAt,
            category: category,
            tags: item.categories.isEmpty
                ? _classifier.extractTags(item.title)
                : item.categories.take(6).toList(),
            confidence: _confidence(item, plain),
            momentum: 0,
            language: _detectLanguage(plain),
            titleFingerprint: _deduplicator.titleFingerprint(item.title),
            url: item.link,
          ),
        );
      }

      return FeedSyncResult(
        source: source,
        articles: accepted,
        skipped: skipped,
        etag: response.etag,
        lastModified: response.lastModified,
        startedAt: started,
        feedTitle: feed.title,
        newValidators: true,
      );
    } on FeedParseException catch (error) {
      return FeedSyncResult.failure(
        source: source,
        startedAt: started,
        error: error.message,
      );
    } on NetworkException catch (error) {
      return FeedSyncResult.failure(
        source: source,
        startedAt: started,
        error: error.message,
      );
    }
  }

  Future<String?> _fetchBody(String link) async {
    try {
      final FetchResult page = await _client.get(Uri.parse(link));
      if (page.statusCode >= 200 && page.statusCode < 300) {
        return _extractor.extract(page.body, pageUrl: link);
      }
    } catch (_) {
      // Fall back to the feed-provided content.
    }
    return null;
  }

  double _confidence(ParsedFeedItem item, String body) {
    double score = 0.55;
    if (body.length > 800) {
      score += 0.15;
    }
    if (item.summary.length > 40) {
      score += 0.1;
    }
    if (item.author.isNotEmpty) {
      score += 0.08;
    }
    if (item.publishedAt.isBefore(DateTime.now())) {
      score += 0.07;
    }
    return score.clamp(0, 0.95);
  }

  String _detectLanguage(String text) {
    if (text.isEmpty) {
      return 'en';
    }
    final int cjk = RegExp(r'[一-鿿]').allMatches(text).length;
    return cjk / text.length > 0.15 ? 'zh' : 'en';
  }

  String _firstSentence(String text) {
    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final Match? match = RegExp(r'[^。！？.!?]+[。！？.!?]').firstMatch(trimmed);
    final String sentence = (match?.group(0) ?? trimmed).trim();
    return sentence.length > 180 ? '${sentence.substring(0, 180)}…' : sentence;
  }
}

class FeedSyncResult {
  const FeedSyncResult({
    required this.source,
    required this.articles,
    required this.skipped,
    required this.startedAt,
    this.etag,
    this.lastModified,
    this.feedTitle,
    this.error,
    this.newValidators = false,
    this.notModified = false,
  });

  factory FeedSyncResult.notModifiedResult({
    required FeedSource source,
    required DateTime startedAt,
  }) {
    return FeedSyncResult(
      source: source,
      articles: const <Article>[],
      skipped: 0,
      startedAt: startedAt,
      notModified: true,
    );
  }

  factory FeedSyncResult.failure({
    required FeedSource source,
    required DateTime startedAt,
    required String error,
  }) {
    return FeedSyncResult(
      source: source,
      articles: const <Article>[],
      skipped: 0,
      startedAt: startedAt,
      error: error,
    );
  }

  final FeedSource source;
  final List<Article> articles;
  final int skipped;
  final DateTime startedAt;
  final String? etag;
  final String? lastModified;
  final String? feedTitle;
  final String? error;

  /// True when the response carried fresh ETag/Last-Modified validators that
  /// should be persisted on the source.
  final bool newValidators;

  /// True when the server replied 304 Not Modified.
  final bool notModified;

  bool get succeeded => error == null;

  Duration get elapsed => DateTime.now().difference(startedAt);
}
