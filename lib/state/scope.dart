// ignore_for_file: deprecated_member_use
import 'package:flutter/widgets.dart';

import 'app_store.dart';

/// Zero-dependency replacement for provider/riverpod.
class SignalisScope extends InheritedNotifier<AppStore> {
  const SignalisScope({
    super.key,
    required AppStore store,
    required Widget child,
  }) : super(notifier: store, child: child);

  static AppStore watch(BuildContext context) {
    final SignalisScope? scope =
        context.dependOnInheritedWidgetOfExactType<SignalisScope>();
    assert(scope != null, 'SignalisScope is missing above this widget');
    return scope!.notifier!;
  }

  static AppStore read(BuildContext context) {
    final SignalisScope? scope =
        context.getInheritedWidgetOfExactType<SignalisScope>();
    assert(scope != null, 'SignalisScope is missing above this widget');
    return scope!.notifier!;
  }
}
