// Renders the app with real RSS data captured in test/fixtures/live-snapshot.json.
// Runs offline in CI; regenerate the fixture with SIGNALIS_LIVE_TEST=1 tooling.
// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/core/clock.dart';
import 'package:signalis/data/local/json_file_store.dart';
import 'package:signalis/data/local/local_snapshot_store.dart';
import 'package:signalis/data/repositories/signalis_repository.dart';
import 'package:signalis/shell/app_shell.dart';
import 'package:signalis/state/app_store.dart';
import 'package:signalis/state/scope.dart';
import 'package:signalis/theme/theme.dart';

void main() {
  testWidgets(
    'live snapshot screenshots',
    (WidgetTester tester) async {
      AppClock.now = () => DateTime(2026, 12, 5, 22, 0);
      addTearDown(() => AppClock.now = DateTime.now);

      final File fixture = File('test/fixtures/live-snapshot.json');
      expect(fixture.existsSync(), isTrue);

      final AppStore store = AppStore(
        repository: InMemoryMutableRepository(articles: const []),
        snapshotStore: LocalSnapshotStore(store: JsonFileStore(fixture)),
      );
      addTearDown(store.dispose);
      // Real file I/O must run outside the fake-async zone.
      await tester.runAsync(store.loadLocalSnapshot);
      // ignore: avoid_print
      print('loaded live=${store.articles.length}');
      expect(store.articles.length, greaterThan(20));

      tester.view.physicalSize = const Size(1440, 960);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        SignalisScope(
          store: store,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildSignalisTheme(),
            home: const AppShell(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await expectLater(
        find.byType(AppShell),
        matchesGoldenFile('goldens/live_today_desktop.png'),
      );

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.byIcon(Icons.explore_outlined),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await expectLater(
        find.byType(AppShell),
        matchesGoldenFile('goldens/live_discover_desktop.png'),
      );
    },
    skip: !Platform.isWindows,
  );
}
