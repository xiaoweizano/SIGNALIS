// ignore_for_file: deprecated_member_use
import 'package:flutter/widgets.dart';

import 'strings.dart';

/// Exposes the selected [AppLanguage] to the widget tree.
class AppLanguageScope extends InheritedWidget {
  const AppLanguageScope({
    super.key,
    required this.language,
    required super.child,
  });

  final AppLanguage language;

  static AppLanguage languageOf(BuildContext context) {
    final AppLanguageScope? scope =
        context.dependOnInheritedWidgetOfExactType<AppLanguageScope>();
    return scope?.language ?? AppLanguage.zh;
  }

  @override
  bool updateShouldNotify(AppLanguageScope oldWidget) =>
      oldWidget.language != language;
}
