// ignore_for_file: deprecated_member_use
import 'package:flutter/foundation.dart';

import '../../core/stable_hash.dart';
import '../../models/article.dart';

/// Tag, topic and reading-history model layered on the article store.
class LibraryService extends ChangeNotifier {
  LibraryService();

  final Map<String, Set<String>> _tagsByArticle = <String, Set<String>>{};
  final Set<String> _readLater = <String>{};
  final Set<String> _favorites = <String>{};
  final Map<String, ReadingRecord> _records = <String, ReadingRecord>{};
  final Map<String, Topic> _topics = <String, Topic>{};

  Set<String> get readLaterIds => Set<String>.unmodifiable(_readLater);

  Set<String> get favoriteIds => Set<String>.unmodifiable(_favorites);

  List<ReadingRecord> get records => List<ReadingRecord>.unmodifiable(
        _records.values.toList()
          ..sort((ReadingRecord a, ReadingRecord b) =>
              b.lastOpenedAt.compareTo(a.lastOpenedAt)),
      );

  List<Topic> get topics => List<Topic>.unmodifiable(_topics.values);

  Set<String> tagsFor(String articleId) =>
      Set<String>.unmodifiable(_tagsByArticle[articleId] ?? const <String>{});

  Set<String> get allTags =>
      _tagsByArticle.values.expand((Set<String> tags) => tags).toSet();

  int articlesForTag(String tag) => _tagsByArticle.values
      .where((Set<String> tags) => tags.contains(tag))
      .length;

  void setFavoriteAll(Set<String> ids) {
    _favorites
      ..clear()
      ..addAll(ids);
  }

  void setReadLaterAll(Set<String> ids) {
    _readLater
      ..clear()
      ..addAll(ids);
  }

  void setFavorite(String articleId, bool value) {
    final bool changed =
        value ? _favorites.add(articleId) : _favorites.remove(articleId);
    if (changed) {
      notifyListeners();
    }
  }

  void setReadLater(String articleId, bool value) {
    final bool changed =
        value ? _readLater.add(articleId) : _readLater.remove(articleId);
    if (changed) {
      notifyListeners();
    }
  }

  void addTag(String articleId, String tag) {
    final String normalized = tag.trim().replaceFirst('#', '');
    if (normalized.isEmpty) {
      return;
    }
    _tagsByArticle.putIfAbsent(articleId, () => <String>{}).add(normalized);
    notifyListeners();
  }

  void removeTag(String articleId, String tag) {
    final Set<String>? tags = _tagsByArticle[articleId];
    if (tags != null && tags.remove(tag)) {
      if (tags.isEmpty) {
        _tagsByArticle.remove(articleId);
      }
      notifyListeners();
    }
  }

  void setTags(String articleId, Iterable<String> tags) {
    final Set<String> normalized = tags
        .map((String tag) => tag.trim().replaceFirst('#', ''))
        .where((String tag) => tag.isNotEmpty)
        .toSet();
    if (normalized.isEmpty) {
      _tagsByArticle.remove(articleId);
    } else {
      _tagsByArticle[articleId] = normalized;
    }
    notifyListeners();
  }

  /// Records an open event; increments open count and updates completion.
  void recordOpen(
    String articleId, {
    String sourceName = '',
    String title = '',
    DateTime? at,
    double completion = 0,
    int readSeconds = 0,
  }) {
    _updateRecord(
      articleId,
      at: at,
      title: title,
      sourceName: sourceName,
      incrementOpen: true,
      completion: completion,
      readSeconds: readSeconds,
    );
  }

  /// Accrues reading time / completion without counting another open.
  /// Called while the article page is visible and again when it closes.
  void recordReading({
    required String articleId,
    required int readSeconds,
    double completion = 0,
    String title = '',
    String sourceName = '',
    DateTime? at,
  }) {
    if (readSeconds <= 0 && completion <= 0) {
      return;
    }
    _updateRecord(
      articleId,
      at: at,
      title: title,
      sourceName: sourceName,
      incrementOpen: false,
      completion: completion,
      readSeconds: readSeconds,
    );
  }

  void _updateRecord(
    String articleId, {
    required bool incrementOpen,
    DateTime? at,
    String title = '',
    String sourceName = '',
    double completion = 0,
    int readSeconds = 0,
  }) {
    final DateTime now = at ?? DateTime.now();
    final ReadingRecord? existing = _records[articleId];
    if (existing == null && !incrementOpen) {
      // Nothing to accrue against yet; the open handler creates the record.
      return;
    }
    _records[articleId] = ReadingRecord(
      articleId: articleId,
      title: title.isEmpty ? (existing?.title ?? '') : title,
      sourceName:
          sourceName.isEmpty ? (existing?.sourceName ?? '') : sourceName,
      openCount: (existing?.openCount ?? 0) + (incrementOpen ? 1 : 0),
      firstOpenedAt: existing?.firstOpenedAt ?? now,
      lastOpenedAt: now,
      completion: completion > (existing?.completion ?? 0)
          ? completion
          : (existing?.completion ?? 0),
      readSeconds: (existing?.readSeconds ?? 0) + readSeconds,
    );
    notifyListeners();
  }

  /// Total reading time across all records, in seconds.
  int get totalReadSeconds => _records.values
      .fold(0, (int sum, ReadingRecord record) => sum + record.readSeconds);

  /// Today's reading time, using the record's last-open day.
  int readSecondsToday(DateTime now) => _records.values
      .where((ReadingRecord record) =>
          record.lastOpenedAt.year == now.year &&
          record.lastOpenedAt.month == now.month &&
          record.lastOpenedAt.day == now.day)
      .fold(0, (int sum, ReadingRecord record) => sum + record.readSeconds);

  void clearHistory() {
    _records.clear();
    notifyListeners();
  }

  Topic createTopic(String name, Iterable<String> articleIds, {String? note}) {
    final Topic topic = Topic(
      id: 'topic-${stableHash(name.trim())}',
      name: name.trim(),
      articleIds: articleIds.toList(),
      note: note,
      createdAt: DateTime.now(),
    );
    _topics[topic.id] = topic;
    notifyListeners();
    return topic;
  }

  void addToTopic(String topicId, String articleId) {
    final Topic? topic = _topics[topicId];
    if (topic == null || topic.articleIds.contains(articleId)) {
      return;
    }
    _topics[topicId] = topic.copyWith(
      articleIds: <String>[...topic.articleIds, articleId],
    );
    notifyListeners();
  }

  void removeTopic(String topicId) {
    if (_topics.remove(topicId) != null) {
      notifyListeners();
    }
  }

  /// Articles carrying every tag in [tags] (AND semantics).
  List<Article> filterByTags(List<Article> articles, Set<String> tags) {
    if (tags.isEmpty) {
      return articles;
    }
    return articles.where((Article article) {
      final Set<String> articleTags = _tagsByArticle[article.id] ?? <String>{};
      return tags.every(articleTags.contains);
    }).toList();
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'favorites': _favorites.toList(),
        'readLater': _readLater.toList(),
        'tags': <String, dynamic>{
          for (final MapEntry<String, Set<String>> entry
              in _tagsByArticle.entries)
            entry.key: entry.value.toList(),
        },
        'records': <String, dynamic>{
          for (final MapEntry<String, ReadingRecord> entry in _records.entries)
            entry.key: entry.value.toJson(),
        },
        'topics': <String, dynamic>{
          for (final MapEntry<String, Topic> entry in _topics.entries)
            entry.key: entry.value.toJson(),
        },
      };

  void loadJson(Map<String, dynamic> json) {
    _favorites
      ..clear()
      ..addAll(_stringList(json['favorites']));
    _readLater
      ..clear()
      ..addAll(_stringList(json['readLater']));
    _tagsByArticle.clear();
    final Object? tags = json['tags'];
    if (tags is Map<String, dynamic>) {
      for (final MapEntry<String, dynamic> entry in tags.entries) {
        _tagsByArticle[entry.key] = _stringList(entry.value).toSet();
      }
    }
    _records.clear();
    final Object? records = json['records'];
    if (records is Map<String, dynamic>) {
      for (final MapEntry<String, dynamic> entry in records.entries) {
        final Object? value = entry.value;
        if (value is Map<String, dynamic>) {
          _records[entry.key] = ReadingRecord.fromJson(entry.key, value);
        }
      }
    }
    _topics.clear();
    final Object? topics = json['topics'];
    if (topics is Map<String, dynamic>) {
      for (final MapEntry<String, dynamic> entry in topics.entries) {
        final Object? value = entry.value;
        if (value is Map<String, dynamic>) {
          _topics[entry.key] = Topic.fromJson(entry.key, value);
        }
      }
    }
    notifyListeners();
  }

  Iterable<String> _stringList(Object? value) =>
      value is List ? value.whereType<String>() : const <String>[];
}

class ReadingRecord {
  const ReadingRecord({
    required this.articleId,
    required this.title,
    required this.sourceName,
    required this.openCount,
    required this.firstOpenedAt,
    required this.lastOpenedAt,
    required this.completion,
    required this.readSeconds,
  });

  final String articleId;
  final String title;
  final String sourceName;
  final int openCount;
  final DateTime firstOpenedAt;
  final DateTime lastOpenedAt;

  /// Best completion ratio recorded, 0..1.
  final double completion;
  final int readSeconds;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'title': title,
        'sourceName': sourceName,
        'openCount': openCount,
        'firstOpenedAt': firstOpenedAt.toIso8601String(),
        'lastOpenedAt': lastOpenedAt.toIso8601String(),
        'completion': completion,
        'readSeconds': readSeconds,
      };

  factory ReadingRecord.fromJson(String id, Map<String, dynamic> json) =>
      ReadingRecord(
        articleId: id,
        title: json['title'] as String? ?? '',
        sourceName: json['sourceName'] as String? ?? '',
        openCount: (json['openCount'] as num?)?.toInt() ?? 0,
        firstOpenedAt:
            DateTime.tryParse(json['firstOpenedAt'] as String? ?? '') ??
                DateTime.now(),
        lastOpenedAt:
            DateTime.tryParse(json['lastOpenedAt'] as String? ?? '') ??
                DateTime.now(),
        completion: (json['completion'] as num?)?.toDouble() ?? 0,
        readSeconds: (json['readSeconds'] as num?)?.toInt() ?? 0,
      );
}

class Topic {
  const Topic({
    required this.id,
    required this.name,
    required this.articleIds,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String name;
  final List<String> articleIds;
  final DateTime createdAt;
  final String? note;

  Topic copyWith({String? name, List<String>? articleIds, String? note}) =>
      Topic(
        id: id,
        name: name ?? this.name,
        articleIds: articleIds ?? this.articleIds,
        createdAt: createdAt,
        note: note ?? this.note,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'articleIds': articleIds,
        'createdAt': createdAt.toIso8601String(),
        'note': note,
      };

  factory Topic.fromJson(String id, Map<String, dynamic> json) => Topic(
        id: id,
        name: json['name'] as String? ?? '',
        articleIds: (json['articleIds'] as List<dynamic>? ?? <dynamic>[])
            .whereType<String>()
            .toList(),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        note: json['note'] as String?,
      );
}
