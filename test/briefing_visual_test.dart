// Renders the briefing page with a generated rule briefing (offline).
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
    'briefing page golden',
    (WidgetTester tester) async {
      AppClock.now = () => DateTime(2026, 12, 5, 22, 0);
      addTearDown(() => AppClock.now = DateTime.now);

      final AppStore store = AppStore(
        repository: InMemoryMutableRepository(articles: const []),
        snapshotStore: LocalSnapshotStore(
          store: JsonFileStore(File('test/fixtures/live-snapshot.json')),
        ),
      );
      addTearDown(store.dispose);
      await tester.runAsync(store.loadLocalSnapshot);
      await tester.runAsync(store.generateBriefing);

      tester.view.physicalSize = const Size(1440, 1100);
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
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.byIcon(Icons.article_outlined),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(
        find.byType(AppShell),
        matchesGoldenFile('goldens/briefing_desktop.png'),
      );
    },
    skip: !Platform.isWindows,
  );
}
