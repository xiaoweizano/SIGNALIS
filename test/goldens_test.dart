// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/core/clock.dart';
import 'package:signalis/main.dart';
import 'package:signalis/shell/app_shell.dart';

void main() {
  final bool onWindows = Platform.isWindows;

  setUp(() {
    AppClock.now = () => DateTime(2026, 12, 5, 22, 0);
  });
  tearDown(() {
    AppClock.now = DateTime.now;
  });

  Future<void> pumpDesktop(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const SignalisApp());
    await tester.pumpAndSettle();
  }

  testWidgets(
    'today desktop golden',
    (WidgetTester tester) async {
      await pumpDesktop(tester);
      await expectLater(
        find.byType(AppShell),
        matchesGoldenFile('goldens/today_desktop.png'),
      );
    },
    skip: !onWindows,
  );

  testWidgets(
    'discover desktop golden',
    (WidgetTester tester) async {
      await pumpDesktop(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.byIcon(Icons.explore_outlined),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(AppShell),
        matchesGoldenFile('goldens/discover_desktop.png'),
      );
    },
    skip: !onWindows,
  );

  testWidgets(
    'github radar desktop golden',
    (WidgetTester tester) async {
      await pumpDesktop(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.byIcon(Icons.hub_outlined),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(AppShell),
        matchesGoldenFile('goldens/github_radar_desktop.png'),
      );
    },
    skip: !onWindows,
  );

  testWidgets(
    'today mobile golden',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SignalisApp());
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(AppShell),
        matchesGoldenFile('goldens/today_mobile.png'),
      );
    },
    skip: !onWindows,
  );
}
