// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/main.dart';

void main() {
  testWidgets('renders the product shell on desktop', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SignalisApp());
    await tester.pumpAndSettle();

    expect(find.text('今日情报'), findsOneWidget);
    expect(find.text('SEE WHAT COMES NEXT.'), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
  });

  testWidgets('navigates between primary sections', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SignalisApp());
    await tester.pumpAndSettle();

    final Finder rail = find.byType(NavigationRail);
    await tester.tap(
      find.descendant(
        of: rail,
        matching: find.byIcon(Icons.explore_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('discover-page')),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: rail,
        matching: find.byIcon(Icons.hub_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('github-radar-page')),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: rail,
        matching: find.byIcon(Icons.bookmarks_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('library-page')),
      findsOneWidget,
    );
  });

  testWidgets('Ctrl+2 jumps to Discover and Ctrl+K focuses search', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SignalisApp());
    await tester.pumpAndSettle();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    final NavigationRail rail = tester.widget<NavigationRail>(
      find.byType(NavigationRail),
    );
    expect(rail.selectedIndex, 1);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    final EditableText search = tester.widget<EditableText>(
      find.byType(EditableText).first,
    );
    expect(search.focusNode.hasFocus, isTrue);
  });
}
