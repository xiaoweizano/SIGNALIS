// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import 'data/local/json_file_store.dart';
import 'core/app_paths.dart';
import 'shell/app_shell.dart';
import 'state/app_store.dart';
import 'core/language_scope.dart';
import 'state/scope.dart';
import 'theme/theme.dart';

class SignalisApp extends StatefulWidget {
  const SignalisApp({super.key});

  @override
  State<SignalisApp> createState() => _SignalisAppState();
}

class _SignalisAppState extends State<SignalisApp> {
  late final AppStore _store = AppStore();

  @override
  void initState() {
    super.initState();
    _store.loadLocalSnapshot();
    _store.loadTranslationCache();
    _store.configureAiProvider();
    _store.loadLibraryState();
    _store.loadSettings();
    _store.loadBriefings();
    _store.loadFollows();
    _store.loadSyncFailures();
    _store.loadAiSummaries();
    JsonFileStore.cleanupOrphanTempFiles(AppPaths.dataDirectory);
    _store.tray.onEvent = _store.handleTrayEvent;
    WidgetsBinding.instance.addPostFrameCallback((_) => _store.tray.attach());
  }

  @override
  void dispose() {
    // Fire-and-forget final flush; individual mutations already persist.
    _store.flushAll();
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SignalisScope(
      store: _store,
      child: AnimatedBuilder(
        animation: _store,
        builder: (BuildContext context, Widget? _) => AppLanguageScope(
          language: _store.language,
          child: MaterialApp(
            title: 'SIGNALIS',
            debugShowCheckedModeBanner: false,
            theme: buildSignalisTheme(),
            home: const AppShell(),
          ),
        ),
      ),
    );
  }
}
