// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/features/article/reading_tracker.dart';
import 'package:signalis/services/library/library_service.dart';

void main() {
  group('LibraryService reading time', () {
    test('recordReading accrues without counting a new open', () {
      final LibraryService library = LibraryService();
      library.recordOpen('a', title: 'T', sourceName: 'S');
      expect(library.records.single.openCount, 1);
      expect(library.records.single.readSeconds, 0);

      library.recordReading(articleId: 'a', readSeconds: 30, completion: 0.4);
      library.recordReading(articleId: 'a', readSeconds: 15, completion: 0.9);

      final ReadingRecord record = library.records.single;
      expect(record.openCount, 1,
          reason: 'accrual must not inflate open count');
      expect(record.readSeconds, 45);
      expect(record.completion, 0.9, reason: 'completion keeps the maximum');
    });

    test('recordReading is ignored for an unknown article', () {
      final LibraryService library = LibraryService();
      library.recordReading(articleId: 'missing', readSeconds: 10);
      expect(library.records, isEmpty);
    });

    test('zero-second reports are ignored', () {
      final LibraryService library = LibraryService();
      library.recordOpen('a');
      library.recordReading(articleId: 'a', readSeconds: 0);
      expect(library.records.single.readSeconds, 0);
    });

    test('aggregates total and today reading time', () {
      final DateTime today = DateTime(2026, 12, 7, 10);
      final LibraryService library = LibraryService();
      library.recordOpen('a', at: today);
      library.recordReading(articleId: 'a', readSeconds: 120, at: today);
      library.recordOpen('b', at: today.subtract(const Duration(days: 1)));
      library.recordReading(
        articleId: 'b',
        readSeconds: 60,
        at: today.subtract(const Duration(days: 1)),
      );

      expect(library.totalReadSeconds, 180);
      expect(library.readSecondsToday(today), 120);
    });

    test('reading time survives a JSON round-trip', () {
      final LibraryService library = LibraryService();
      library.recordOpen('a', title: 'T');
      library.recordReading(articleId: 'a', readSeconds: 300, completion: 1);

      final LibraryService restored = LibraryService()
        ..loadJson(library.toJson());
      expect(restored.records.single.readSeconds, 300);
      expect(restored.records.single.completion, 1);
    });
  });

  group('formatDuration', () {
    test('renders seconds, minutes and hours', () {
      expect(formatDuration(0), '0秒');
      expect(formatDuration(45), '45秒');
      expect(formatDuration(59), '59秒');
      expect(formatDuration(60), '1分钟');
      expect(formatDuration(125), '2分钟');
      expect(formatDuration(3600), '1小时');
      expect(formatDuration(3900), '1小时5分');
    });
  });

  group('ReadingTracker widget', () {
    testWidgets('reports elapsed time and completion while visible', (
      WidgetTester tester,
    ) async {
      final List<int> seconds = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReadingTracker(
              tick: const Duration(seconds: 1),
              onReport: (int value, double _) => seconds.add(value),
              child: const Text('article body'),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(seconds, isNotEmpty);
      expect(seconds.every((int value) => value >= 0), isTrue);
    });

    testWidgets('short content reports full completion', (
      WidgetTester tester,
    ) async {
      double? completion;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReadingTracker(
              tick: const Duration(seconds: 1),
              onReport: (int _, double value) => completion = value,
              child: const Text('short'),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(completion, isNotNull);
      expect(completion, 1.0);
    });
  });
}
