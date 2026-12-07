import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/data/local/json_file_store.dart';
import 'package:signalis/data/local/local_snapshot_store.dart';
import 'package:signalis/data/repositories/signalis_repository.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/models/feed_source.dart';
import 'package:signalis/services/library/library_service.dart';
import 'package:signalis/state/app_store.dart';

Article _article(String id, {String title = ''}) => Article(
      id: id,
      sourceId: 's',
      sourceName: 'Source',
      title: title.isEmpty ? '标题 $id' : title,
      summary: '摘要',
      content: '正文',
      author: 'A',
      publishedAt: DateTime(2026, 12, 5),
      category: SignalCategory.ai,
      tags: const <String>[],
      confidence: 0.8,
      momentum: 0,
      language: 'zh',
    );

void main() {
  group('LibraryService', () {
    test('favours and read-later sets update', () {
      final LibraryService library = LibraryService();
      library.setFavorite('a', true);
      library.setReadLater('a', true);
      expect(library.favoriteIds, contains('a'));
      expect(library.readLaterIds, contains('a'));
      library.setFavorite('a', false);
      expect(library.favoriteIds, isEmpty);
    });

    test('tags add, remove and filter with AND semantics', () {
      final LibraryService library = LibraryService();
      library.addTag('a', '#AI');
      library.addTag('a', '端侧');
      library.addTag('b', 'AI');
      expect(library.allTags, containsAll(<String>['AI', '端侧']));
      expect(library.tagsFor('a'), <String>{'AI', '端侧'});
      expect(library.articlesForTag('AI'), 2);

      final List<Article> filtered = library.filterByTags(
        <Article>[_article('a'), _article('b'), _article('c')],
        <String>{'AI'},
      );
      expect(filtered.map((Article a) => a.id), <String>['a', 'b']);

      library.removeTag('a', 'AI');
      expect(library.tagsFor('a'), <String>{'端侧'});
    });

    test('reading records accumulate opens', () {
      final LibraryService library = LibraryService();
      library.recordOpen('a', title: '标题 A', sourceName: 'S');
      library.recordOpen('a', readSeconds: 30, completion: 0.6);
      final ReadingRecord record = library.records.single;
      expect(record.openCount, 2);
      expect(record.title, '标题 A');
      expect(record.readSeconds, 30);
      expect(record.completion, 0.6);
      library.clearHistory();
      expect(library.records, isEmpty);
    });

    test('topics create and add articles', () {
      final LibraryService library = LibraryService();
      final Topic topic = library.createTopic('端侧 AI', <String>['a']);
      library.addToTopic(topic.id, 'b');
      expect(library.topics.single.articleIds, <String>['a', 'b']);
      library.removeTopic(topic.id);
      expect(library.topics, isEmpty);
    });

    test('round-trips JSON', () {
      final LibraryService library = LibraryService();
      library.setFavorite('a', true);
      library.setReadLater('b', true);
      library.addTag('a', 'tag');
      library.recordOpen('a', title: 't', sourceName: 's');
      library.createTopic('topic', <String>['a']);

      final LibraryService restored = LibraryService()
        ..loadJson(
            jsonDecode(jsonEncode(library.toJson())) as Map<String, dynamic>);
      expect(restored.favoriteIds, contains('a'));
      expect(restored.readLaterIds, contains('b'));
      expect(restored.tagsFor('a'), <String>{'tag'});
      expect(restored.records.single.title, 't');
      expect(restored.topics.single.name, 'topic');
    });
  });

  group('AppStore library integration', () {
    late AppStore store;
    late Directory temp;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('signalis_library_test_');
      store = AppStore(
        repository: InMemoryMutableRepository(
          articles: <Article>[_article('a'), _article('b')],
          sources: const <FeedSource>[],
        ),
        snapshotStore: LocalSnapshotStore(
          store: JsonFileStore(File('${temp.path}/cache.json')),
        ),
      );
    });

    tearDown(() {
      store.dispose();
      temp.deleteSync(recursive: true);
    });

    test('toggling favourite syncs to the library service', () {
      store.toggleFavorite('a');
      expect(store.library.favoriteIds, contains('a'));
      expect(store.favorites.map((Article a) => a.id), contains('a'));
      store.toggleFavorite('a');
      expect(store.library.favoriteIds, isEmpty);
    });

    test('marking read records reading history', () {
      store.markRead('a');
      expect(store.readingRecords, hasLength(1));
      expect(store.readingRecords.single.articleId, 'a');
      expect(store.readingRecords.single.title, '标题 a');
    });

    test('tag filters apply to tagFiltered', () {
      store.addTag('a', 'AI');
      store.addTag('b', 'AI');
      store.addTag('b', 'chips');
      store.toggleTagFilter('AI');
      expect(store.tagFiltered, hasLength(2));
      store.toggleTagFilter('chips');
      expect(store.tagFiltered.map((Article a) => a.id), <String>['b']);
      store.clearTagFilters();
      expect(store.activeTags, isEmpty);
    });

    test('topics are created through the store', () {
      final Topic topic = store.createTopic('端侧', <String>['a']);
      expect(store.topics.single.id, topic.id);
      store.removeTopic(topic.id);
      expect(store.topics, isEmpty);
    });
  });
}
