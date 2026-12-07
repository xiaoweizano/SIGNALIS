// Live translation test (MyMemory free API). Skipped unless SIGNALIS_LIVE_TEST=1.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/services/translate/translation_engine.dart';
import 'package:signalis/services/translate/translation_providers.dart';
import 'package:signalis/services/translate/translation_transport.dart';

void main() {
  test(
    'translates English to Chinese via MyMemory',
    () async {
      final HttpTranslationTransport transport = HttpTranslationTransport();
      addTearDown(transport.close);
      final TranslationEngine engine = TranslationEngine(
        provider: GoogleTranslateFreeProvider(transport: transport),
      );
      final BilingualDocument doc = await engine.translateArticle(
        text: 'Open-weight coding agents now match closed models on many '
            'repository-level benchmarks.',
        targetLanguage: 'zh',
        sourceLanguage: 'en',
      );
      // ignore: avoid_print
      print('source=${doc.sourceLanguage} target=${doc.targetLanguage} '
          'segments=${doc.segments.length} error=${doc.error}');
      for (final BilingualSegment segment in doc.segments) {
        // ignore: avoid_print
        print('  EN: ${segment.original}');
        // ignore: avoid_print
        print('  ZH: ${segment.translated}');
      }
      expect(doc.error, isNull);
      expect(doc.segments.single.translated, isNotEmpty);
    },
    timeout: const Timeout(Duration(minutes: 2)),
    skip: Platform.environment['SIGNALIS_LIVE_TEST'] != '1'
        ? 'set SIGNALIS_LIVE_TEST=1 to run live network tests'
        : false,
  );
}
