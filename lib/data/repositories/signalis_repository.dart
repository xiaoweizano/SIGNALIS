import '../mock/seed_data.dart';
import '../../models/article.dart';
import '../../models/briefing.dart';
import '../../models/feed_source.dart';
import '../../models/repo.dart';

abstract interface class SignalisRepository {
  List<Article> articles();

  List<Repo> repos();

  List<FeedSource> sources();

  List<Briefing> briefings();
}

class InMemorySignalisRepository implements SignalisRepository {
  InMemorySignalisRepository({
    List<Article>? articles,
    List<Repo>? repos,
    List<FeedSource>? sources,
    List<Briefing>? briefings,
  })  : _articles = List<Article>.of(articles ?? seedArticles()),
        _repos = List<Repo>.of(repos ?? seedRepos()),
        _sources = List<FeedSource>.of(sources ?? seedSources()),
        _briefings = List<Briefing>.of(briefings ?? seedBriefings());

  final List<Article> _articles;
  final List<Repo> _repos;
  final List<FeedSource> _sources;
  final List<Briefing> _briefings;

  @override
  List<Article> articles() => List<Article>.unmodifiable(_articles);

  @override
  List<Repo> repos() => List<Repo>.unmodifiable(_repos);

  @override
  List<FeedSource> sources() => List<FeedSource>.unmodifiable(_sources);

  @override
  List<Briefing> briefings() => List<Briefing>.unmodifiable(_briefings);
}

/// Mutating repository used by the RSS engine and the app store.
abstract interface class MutableSignalisRepository
    implements SignalisRepository {
  void addArticles(Iterable<Article> articles);

  void replaceSource(FeedSource source);

  void addSource(FeedSource source);

  void removeSource(String id);

  void removeArticlesWhere(bool Function(Article article) predicate);
}

class InMemoryMutableRepository extends InMemorySignalisRepository
    implements MutableSignalisRepository {
  InMemoryMutableRepository({
    super.articles,
    super.repos,
    super.sources,
    super.briefings,
  });

  @override
  void addArticles(Iterable<Article> articles) {
    final Set<String> ids =
        _articles.map((Article article) => article.id).toSet();
    _articles.addAll(
      articles.where((Article article) => !ids.contains(article.id)),
    );
  }

  @override
  void replaceSource(FeedSource source) {
    final int index =
        _sources.indexWhere((FeedSource item) => item.id == source.id);
    if (index >= 0) {
      _sources[index] = source;
    }
  }

  @override
  void addSource(FeedSource source) {
    if (_sources.any((FeedSource item) => item.id == source.id)) {
      replaceSource(source);
      return;
    }
    _sources.add(source);
  }

  @override
  void removeSource(String id) {
    _sources.removeWhere((FeedSource source) => source.id == id);
  }

  @override
  void removeArticlesWhere(bool Function(Article article) predicate) {
    _articles.removeWhere(predicate);
  }
}
