import '../../models/article.dart';

/// In-memory inverted index for full-text search. CJK text is indexed as
/// unigrams+bigrams; latin text as lower-cased words. This is the SDK-only
/// fallback documented in docs/DEPENDENCIES.md; SQLite FTS5 can replace it
/// behind the same API later.
class FullTextIndex {
  final Map<String, Set<String>> _postings = <String, Set<String>>{};
  final Map<String, String> _titles = <String, String>{};

  int get documentCount => _titles.length;

  void add(Article article) {
    remove(article.id);
    _titles[article.id] = article.title;
    final String text = <String>[
      article.title,
      article.summary,
      article.content,
      article.sourceName,
      article.category.label,
      ...article.tags,
    ].join(' ').toLowerCase();
    for (final String token in tokenize(text)) {
      _postings.putIfAbsent(token, () => <String>{}).add(article.id);
    }
  }

  void addAll(Iterable<Article> articles) {
    for (final Article article in articles) {
      add(article);
    }
  }

  void remove(String id) {
    _titles.remove(id);
    for (final Set<String> ids in _postings.values) {
      ids.remove(id);
    }
  }

  bool contains(String id) => _titles.containsKey(id);

  /// Returns matching ids ranked by number of matched query tokens, then by
  /// title hits. Empty query returns an empty result.
  List<String> search(String query, {int limit = 50}) {
    final List<String> tokens = tokenize(query.toLowerCase()).toList();
    if (tokens.isEmpty) {
      return const <String>[];
    }
    // Single CJK characters are weak signals (e.g. "的", "不"): only use them
    // when the whole query is one character. Otherwise require every CJK
    // bigram / latin word to match (AND semantics), which avoids matching
    // almost every Chinese article.
    final bool singleCharQuery = query.trim().length == 1;
    final List<String> significant = tokens
        .where((String token) => singleCharQuery || token.length >= 2)
        .toList();
    if (significant.isEmpty) {
      significant.addAll(tokens);
    }
    final Map<String, int> scores = <String, int>{};
    for (final String token in significant.toSet()) {
      final Set<String>? ids = _postings[token];
      if (ids == null) {
        continue;
      }
      for (final String id in ids) {
        scores.update(id, (int value) => value + 1, ifAbsent: () => 1);
      }
    }
    if (!singleCharQuery && significant.length > 1) {
      scores.removeWhere(
        (String id, int score) => score < significant.toSet().length,
      );
    }
    final List<String> titleTokens = tokenize(query.toLowerCase()).toList();
    final List<MapEntry<String, int>> ranked = scores.entries.toList()
      ..sort((MapEntry<String, int> a, MapEntry<String, int> b) {
        final int byScore = b.value.compareTo(a.value);
        if (byScore != 0) {
          return byScore;
        }
        final String titleA = (_titles[a.key] ?? '').toLowerCase();
        final String titleB = (_titles[b.key] ?? '').toLowerCase();
        final int titleHitA = titleTokens.where(titleA.contains).length;
        final int titleHitB = titleTokens.where(titleB.contains).length;
        return titleHitB.compareTo(titleHitA);
      });
    return ranked.take(limit).map((MapEntry<String, int> e) => e.key).toList();
  }

  Set<String> tokenize(String text) {
    final Set<String> tokens = <String>{};
    final RegExp cjk = RegExp(r'[一-鿿]');
    // Emit single characters and adjacent bigrams only; keeping runs of any
    // length would produce tokens that never appear in the index.
    String? previous;
    for (final String char in text.split('')) {
      if (cjk.hasMatch(char)) {
        tokens.add(char);
        if (previous != null) {
          tokens.add('$previous$char');
        }
        previous = char;
      } else {
        previous = null;
      }
    }
    // Latin/digit words only. A run of CJK is already covered by the
    // character + bigram pass above; adding the whole run would create tokens
    // that never match partially.
    final RegExp latin = RegExp(r'[A-Za-z0-9]');
    for (final String word in text
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
        .split(' ')) {
      if (word.length >= 2 && latin.hasMatch(word)) {
        tokens.add(word);
      } else if (RegExp(r'^\d+$').hasMatch(word)) {
        tokens.add(word);
      }
    }
    tokens.remove('');
    return tokens;
  }
}
