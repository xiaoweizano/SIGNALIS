import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/services/translate/translation_engine.dart';
import 'package:signalis/services/translate/translation_providers.dart';
import 'package:signalis/services/translate/translation_support.dart';
import 'package:signalis/services/translate/translation_transport.dart';

class _FakeTransport implements TranslationTransport {
  _FakeTransport({this.failTimes = 0});

  int failTimes;
  int getCalls = 0;
  int postCalls = 0;
  final List<String> sent = <String>[];

  @override
  Future<String> getJson(Uri uri,
      {Map<String, String> headers = const {}}) async {
    getCalls++;
    if (failTimes > 0) {
      failTimes--;
      throw const TranslationException('temporary');
    }
    sent.add(uri.queryParameters['q'] ?? '');
    return jsonEncode(<String, dynamic>{
      'responseData': <String, dynamic>{
        'translatedText': '译:${uri.queryParameters['q']}',
      },
    });
  }

  @override
  Future<String> postJson(
    Uri uri,
    Map<String, dynamic> body, {
    Map<String, String> headers = const {},
  }) async {
    postCalls++;
    return jsonEncode(<String, dynamic>{
      'translatedText': 'LT:${body['q']}',
    });
  }
}

class _FakeProvider implements TranslationProvider {
  _FakeProvider();

  int calls = 0;

  @override
  TranslationProviderInfo get info => const TranslationProviderInfo(
        id: 'fake',
        name: 'Fake',
        requiresKey: false,
      );

  @override
  Future<String> translate(
    String text, {
    required String from,
    required String to,
  }) async {
    calls++;
    return '[$from->$to] $text';
  }
}

void main() {
  group('LanguageDetector', () {
    const LanguageDetector detector = LanguageDetector();

    test('detects CJK, Japanese and Korean', () {
      expect(detector.detect('端侧多模态模型进入 3B 时代'), 'zh');
      expect(detector.detect('これは日本語のテキストです'), 'ja');
      expect(detector.detect('한국어 텍스트입니다'), 'ko');
    });

    test('detects latin languages', () {
      expect(
          detector.detect('The quick brown fox jumps over the lazy dog'), 'en');
      expect(
        detector.detect(
            'Le système est une plateforme des données pour la recherche'),
        'fr',
      );
    });
  });

  group('TextSegmenter', () {
    test('splits on paragraphs and sentence boundaries', () {
      const TextSegmenter segmenter = TextSegmenter(maxChars: 40);
      final List<String> parts = segmenter.split(
        '第一段内容很短。\n\n第二段内容也比较短，但是会被拆开处理。第三段内容。',
      );
      expect(parts.length, greaterThan(1));
      expect(parts.join(), contains('第三段'));
      for (final String part in parts) {
        expect(part.length, lessThanOrEqualTo(40));
      }
    });

    test('hard-splits long unpunctuated text', () {
      const TextSegmenter segmenter = TextSegmenter(maxChars: 10);
      final List<String> parts = segmenter.split('abcdefghijklmnopqrstuvwxyz');
      expect(parts, hasLength(3));
      expect(parts.every((String part) => part.length <= 10), isTrue);
    });
  });

  group('TranslationCache', () {
    test('keys differ by provider and language pair', () {
      final String a = TranslationCache.key(
        provider: 'mymemory',
        from: 'en',
        to: 'zh',
        text: 'hello',
      );
      final String b = TranslationCache.key(
        provider: 'openai',
        from: 'en',
        to: 'zh',
        text: 'hello',
      );
      expect(a, isNot(b));
    });

    test('round-trips through JSON', () {
      final TranslationCache cache = TranslationCache();
      cache.put('k', 'v');
      final TranslationCache restored = TranslationCache()
        ..loadJson(cache.toJson());
      expect(restored.get('k'), 'v');
      expect(restored.size, 1);
    });
  });

  group('MyMemoryProvider', () {
    test('parses translation and decodes entities', () async {
      final _FakeTransport transport = _FakeTransport();
      final MyMemoryProvider provider = MyMemoryProvider(transport: transport);
      final String result = await provider.translate(
        'hello &amp; world',
        from: 'en',
        to: 'zh',
      );
      expect(result, startsWith('译:'));
      expect(transport.getCalls, 1);
      expect(result, contains('hello & world'));
    });
  });

  group('LibreTranslateProvider', () {
    test('posts q/source/target', () async {
      final _FakeTransport transport = _FakeTransport();
      final LibreTranslateProvider provider = LibreTranslateProvider(
        transport: transport,
        endpoint: 'https://libre.example.com/',
      );
      final String result =
          await provider.translate('hello', from: 'en', to: 'zh');
      expect(result, 'LT:hello');
      expect(transport.postCalls, 1);
    });
  });

  group('TranslationEngine', () {
    test('translates with provider and caches results', () async {
      final _FakeProvider provider = _FakeProvider();
      final TranslationEngine engine = TranslationEngine(provider: provider);
      final BilingualDocument first = await engine.translateArticle(
        text: 'hello world',
        targetLanguage: 'zh',
        sourceLanguage: 'en',
      );
      expect(first.segments.single.translated, contains('[en->zh]'));
      expect(first.fromCache, 0);

      final BilingualDocument second = await engine.translateArticle(
        text: 'hello world',
        targetLanguage: 'zh',
        sourceLanguage: 'en',
      );
      expect(second.fromCache, 1);
      expect(provider.calls, 1);
    });

    test('skips translation when source equals target', () async {
      final _FakeProvider provider = _FakeProvider();
      final TranslationEngine engine = TranslationEngine(provider: provider);
      final BilingualDocument doc = await engine.translateArticle(
        text: 'hello',
        targetLanguage: 'en',
        sourceLanguage: 'en',
      );
      expect(doc.segments.single.translated, isEmpty);
      expect(provider.calls, 0);
    });

    test('retries transient failures', () async {
      final _FakeTransport transport = _FakeTransport(failTimes: 1);
      final TranslationEngine engine = TranslationEngine(
        provider: MyMemoryProvider(transport: transport),
        retries: 2,
      );
      final BilingualDocument doc = await engine.translateArticle(
        text: 'hello',
        targetLanguage: 'zh',
        sourceLanguage: 'en',
      );
      expect(doc.error, isNull);
      expect(doc.segments.single.translated, isNotEmpty);
      expect(transport.getCalls, 2);
    });

    test('reports missing credentials without calling provider', () async {
      final _FakeProvider provider = _FakeProvider();
      final TranslationEngine engine = TranslationEngine(provider: provider)
        ..hasCredentials = false;
      final BilingualDocument doc = await engine.translateArticle(
        text: 'hello',
        targetLanguage: 'zh',
        sourceLanguage: 'en',
      );
      expect(doc.missingKey, isTrue);
      expect(doc.error, isNotNull);
      expect(provider.calls, 0);
    });
  });

  group('DeepLProvider', () {
    test('sends auth header and normalises target code', () async {
      final _RecordingTransport transport = _RecordingTransport();
      final DeepLProvider provider = DeepLProvider(
        transport: transport,
        apiKey: 'deepl-secret',
      );
      final String result =
          await provider.translate('hello', from: 'en', to: 'zh');
      expect(result, 'DL:hello');
      expect(transport.lastHeaders['Authorization'],
          'DeepL-Auth-Key deepl-secret');
      expect(transport.lastBody['target_lang'], 'ZH-HANS');
      expect(transport.lastBody['source_lang'], 'EN');
    });

    test('omits source_lang for auto detection', () async {
      final _RecordingTransport transport = _RecordingTransport();
      final DeepLProvider provider =
          DeepLProvider(transport: transport, apiKey: 'k');
      await provider.translate('hello', from: 'auto', to: 'en');
      expect(transport.lastBody.containsKey('source_lang'), isFalse);
    });
  });

  group('GoogleCloudTranslateProvider', () {
    test('posts to v2 endpoint with key and parses translation', () async {
      final _RecordingTransport transport = _RecordingTransport();
      final GoogleCloudTranslateProvider provider =
          GoogleCloudTranslateProvider(transport: transport, apiKey: 'gkey');
      final String result =
          await provider.translate('hello', from: 'en', to: 'ja');
      expect(result, 'GC:hello');
      expect(transport.lastUri!.queryParameters['key'], 'gkey');
      expect(transport.lastBody['target'], 'ja');
    });
  });
}

/// Transport that records the last request and returns canned payloads.
class _RecordingTransport implements TranslationTransport {
  final Map<String, String> lastHeaders = <String, String>{};
  final Map<String, dynamic> lastBody = <String, dynamic>{};
  Uri? lastUri;

  @override
  Future<String> getJson(Uri uri,
      {Map<String, String> headers = const {}}) async {
    lastUri = uri;
    lastHeaders.addAll(headers);
    return jsonEncode(<String, dynamic>{
      'responseData': <String, dynamic>{'translatedText': 'x'},
    });
  }

  @override
  Future<String> postJson(
    Uri uri,
    Map<String, dynamic> body, {
    Map<String, String> headers = const {},
  }) async {
    lastUri = uri;
    lastHeaders
      ..clear()
      ..addAll(headers);
    lastBody
      ..clear()
      ..addAll(body);
    final String text = body['text'] is List
        ? (body['text'] as List).first.toString()
        : body['q'].toString();
    final bool isDeepL = uri.host.contains('deepl');
    return jsonEncode(<String, dynamic>{
      if (isDeepL)
        'translations': <Map<String, String>>[
          <String, String>{'text': 'DL:$text'},
        ]
      else
        'data': <String, dynamic>{
          'translations': <Map<String, String>>[
            <String, String>{'translatedText': 'GC:$text'},
          ],
        },
    });
  }
}
