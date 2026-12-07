import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/data/repositories/signalis_repository.dart';
import 'package:signalis/models/feed_source.dart';
import 'package:signalis/services/rss/sync_failure_log.dart';
import 'package:signalis/state/app_store.dart';

void main() {
  group('SyncFailureLog', () {
    final DateTime at = DateTime(2026, 12, 7, 9);

    test('records newest first and de-duplicates per source', () {
      final SyncFailureLog log = SyncFailureLog();
      log.record('a', 'Feed A', 'timeout', at);
      log.record('b', 'Feed B', 'HTTP 500', at.add(const Duration(minutes: 1)));
      log.record(
          'a', 'Feed A', 'timeout again', at.add(const Duration(minutes: 2)));

      expect(log.length, 2);
      expect(log.entries.first.sourceId, 'a');
      expect(log.entries.first.message, 'timeout again');
      expect(log.failingSourceIds, <String>{'a', 'b'});
    });

    test('caps the number of entries', () {
      final SyncFailureLog log = SyncFailureLog(maxEntries: 3);
      for (int i = 0; i < 6; i++) {
        log.record('s$i', 'S$i', 'err', at);
      }
      expect(log.length, 3);
      expect(log.entries.first.sourceId, 's5');
    });

    test('noteRetry increments the counter without clearing', () {
      final SyncFailureLog log = SyncFailureLog();
      log.record('a', 'A', 'err', at);
      log.noteRetry('a', at);
      log.noteRetry('a', at);
      expect(log.entries.single.retryCount, 2);
      expect(log.failingSourceIds, contains('a'));
    });

    test('clear removes one source, clearAll removes everything', () {
      final SyncFailureLog log = SyncFailureLog();
      log.record('a', 'A', 'e', at);
      log.record('b', 'B', 'e', at);
      log.clear('a');
      expect(log.failingSourceIds, <String>{'b'});
      log.clearAll();
      expect(log.isEmpty, isTrue);
    });

    test('round-trips through JSON', () {
      final SyncFailureLog log = SyncFailureLog();
      log.record('a', 'A', 'err', at);
      log.noteRetry('a', at);
      final SyncFailureLog restored = SyncFailureLog()
        ..loadJson(
            jsonDecode(jsonEncode(log.toJson())) as Map<String, dynamic>);
      expect(restored.length, 1);
      expect(restored.entries.single.retryCount, 1);
    });

    test('summary is localised', () {
      final SyncFailure failure = SyncFailure(
        sourceId: 'a',
        sourceName: 'Feed',
        message: 'timeout',
        at: at,
        retryCount: 2,
      );
      expect(failure.summary('zh'), contains('重试 2 次'));
      expect(failure.summary('en'), contains('2 retries'));
    });
  });

  group('AppStore retrySource', () {
    test('retrying an unknown source returns false', () async {
      final AppStore store = AppStore(repository: InMemoryMutableRepository());
      addTearDown(store.dispose);
      expect(await store.retrySource('missing'), isFalse);
    });

    test('clearSyncFailures resets the log and last error', () async {
      final AppStore store = AppStore(repository: InMemoryMutableRepository());
      addTearDown(store.dispose);
      store.clearSyncFailures();
      expect(store.syncFailures, isEmpty);
      expect(store.lastSyncError, isNull);
    });

    test('failing sources land in the log after a sync', () async {
      final AppStore store = AppStore(
          repository: InMemoryMutableRepository(
        sources: const <FeedSource>[
          FeedSource(
            id: 'bad',
            name: 'Bad Feed',
            url: 'https://invalid.invalid/feed.xml',
            kind: SourceKind.rss,
            category: 'test',
            enabled: true,
            health: SourceHealth.online,
            lastFetchedAt: null,
            articlesToday: 0,
          ),
        ],
      ));
      addTearDown(store.dispose);
      for (final FeedSource source in store.sources) {
        if (source.id != 'bad' && source.enabled) {
          store.toggleSource(source.id);
        }
      }
      await store.syncSources();
      expect(store.syncFailures, isNotEmpty);
      expect(store.syncFailures.single.sourceId, 'bad');
      store.clearSyncFailures();
      expect(store.syncFailures, isEmpty);
    });
  });
}
