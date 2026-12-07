import 'dart:convert';

import 'translation_transport.dart';

/// Language codes used by the translation engine (ISO 639-1).
enum TranslationLanguage {
  zh('中文'),
  en('English'),
  ja('日本語'),
  ko('한국어'),
  fr('Français'),
  de('Deutsch'),
  es('Español');

  const TranslationLanguage(this.label);

  final String label;
}

class TranslationProviderInfo {
  const TranslationProviderInfo({
    required this.id,
    required this.name,
    required this.requiresKey,
    this.requiresEndpoint = false,
  });

  final String id;
  final String name;
  final bool requiresKey;
  final bool requiresEndpoint;
}

abstract interface class TranslationProvider {
  TranslationProviderInfo get info;

  Future<String> translate(
    String text, {
    required String from,
    required String to,
  });
}

/// MyMemory free API. No key required; rate limited and capped per request, so
/// callers should segment long text.
class MyMemoryProvider implements TranslationProvider {
  MyMemoryProvider({
    required this.transport,
    this.email = '',
  });

  final TranslationTransport transport;
  final String email;

  @override
  TranslationProviderInfo get info => const TranslationProviderInfo(
        id: 'mymemory',
        name: 'MyMemory（免费，无需密钥）',
        requiresKey: false,
      );

  @override
  Future<String> translate(
    String text, {
    required String from,
    required String to,
  }) async {
    final Uri uri = Uri.https(
      'api.mymemory.translated.net',
      '/get',
      <String, String>{
        'q': text,
        'langpair': '$from|$to',
        if (email.isNotEmpty) 'de': email,
      },
    );
    final String body = await transport.getJson(uri);
    final Object? decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const TranslationException('unexpected response');
    }
    final Object? data = decoded['responseData'];
    if (data is Map<String, dynamic>) {
      final Object? translated = data['translatedText'];
      if (translated is String && translated.isNotEmpty) {
        return _clean(translated);
      }
    }
    final Object? details = decoded['responseDetails'];
    throw TranslationException(
      'MyMemory: ${details is String && details.isNotEmpty ? details : 'empty translation'}',
    );
  }

  String _clean(String raw) => raw
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
}

/// Keyless fallback via Google's translate endpoint. Undocumented and rate
/// limited, so it sits behind MyMemory in priority order.
class GoogleTranslateFreeProvider implements TranslationProvider {
  GoogleTranslateFreeProvider({required this.transport});

  final TranslationTransport transport;

  @override
  TranslationProviderInfo get info => const TranslationProviderInfo(
        id: 'google-free',
        name: 'Google 翻译（免费备用）',
        requiresKey: false,
      );

  @override
  Future<String> translate(
    String text, {
    required String from,
    required String to,
  }) async {
    final Uri uri = Uri.https(
      'translate.googleapis.com',
      '/translate_a/single',
      <String, String>{
        'client': 'gtx',
        'sl': from,
        'tl': to,
        'dt': 't',
        'q': text,
      },
    );
    final String body = await transport.getJson(uri);
    final Object? decoded = jsonDecode(body);
    if (decoded is List && decoded.isNotEmpty) {
      final Object? sentences = decoded.first;
      if (sentences is List) {
        final StringBuffer buffer = StringBuffer();
        for (final Object? chunk in sentences) {
          if (chunk is List && chunk.isNotEmpty && chunk.first is String) {
            buffer.write(chunk.first as String);
          }
        }
        final String translated = buffer.toString().trim();
        if (translated.isNotEmpty) {
          return translated;
        }
      }
    }
    throw const TranslationException('Google 翻译：空响应');
  }
}

/// LibreTranslate-compatible endpoint (self-hosted or hosted with key).
class LibreTranslateProvider implements TranslationProvider {
  LibreTranslateProvider({
    required this.transport,
    required this.endpoint,
    this.apiKey = '',
  });

  final TranslationTransport transport;
  final String endpoint;
  final String apiKey;

  @override
  TranslationProviderInfo get info => const TranslationProviderInfo(
        id: 'libretranslate',
        name: 'LibreTranslate（自建/可配端点）',
        requiresKey: false,
        requiresEndpoint: true,
      );

  @override
  Future<String> translate(
    String text, {
    required String from,
    required String to,
  }) async {
    final Uri uri = Uri.parse(
      '${endpoint.replaceFirst(RegExp(r'/+$'), '')}/translate',
    );
    final String body = await transport.postJson(uri, <String, dynamic>{
      'q': text,
      'source': from,
      'target': to,
      'format': 'text',
      if (apiKey.isNotEmpty) 'api_key': apiKey,
    });
    final Object? decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      final Object? translated = decoded['translatedText'];
      if (translated is String && translated.isNotEmpty) {
        return translated;
      }
      if (translated is List && translated.isNotEmpty) {
        return translated.first.toString();
      }
    }
    throw const TranslationException('LibreTranslate: empty translation');
  }
}

/// Any OpenAI-compatible /chat/completions endpoint.
class OpenAiCompatibleProvider implements TranslationProvider {
  OpenAiCompatibleProvider({
    required this.transport,
    required this.baseUrl,
    required this.apiKey,
    this.model = 'gpt-4o-mini',
  });

  final TranslationTransport transport;
  final String baseUrl;
  final String apiKey;
  final String model;

  @override
  TranslationProviderInfo get info => const TranslationProviderInfo(
        id: 'openai',
        name: 'OpenAI 兼容接口',
        requiresKey: true,
        requiresEndpoint: true,
      );

  @override
  Future<String> translate(
    String text, {
    required String from,
    required String to,
  }) async {
    final Uri uri = Uri.parse(
      '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/chat/completions',
    );
    final String body = await transport.postJson(
      uri,
      <String, dynamic>{
        'model': model,
        'temperature': 0,
        'messages': <Map<String, String>>[
          <String, String>{
            'role': 'system',
            'content':
                'You are a precise translator. Translate from $from to $to. '
                    'Return only the translation, preserving paragraph breaks.',
          },
          <String, String>{'role': 'user', 'content': text},
        ],
      },
      headers: <String, String>{'Authorization': 'Bearer $apiKey'},
    );
    final Object? decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      final Object? choices = decoded['choices'];
      if (choices is List && choices.isNotEmpty) {
        final Object? first = choices.first;
        if (first is Map<String, dynamic>) {
          final Object? message = first['message'];
          if (message is Map<String, dynamic> && message['content'] is String) {
            return (message['content'] as String).trim();
          }
        }
      }
    }
    throw const TranslationException('OpenAI: unexpected response');
  }
}

/// DeepL REST API (free or pro key selects the endpoint).
class DeepLProvider implements TranslationProvider {
  DeepLProvider({
    required this.transport,
    required this.apiKey,
    this.useFreeEndpoint = true,
  });

  final TranslationTransport transport;
  final String apiKey;
  final bool useFreeEndpoint;

  @override
  TranslationProviderInfo get info => const TranslationProviderInfo(
        id: 'deepl',
        name: 'DeepL',
        requiresKey: true,
      );

  /// DeepL uses upper-case source codes and PT-BR style targets; normalise the
  /// common ISO codes we generate.
  String _code(String language, {required bool target}) {
    final String lower = language.toLowerCase();
    if (target && lower == 'zh') {
      return 'ZH-HANS';
    }
    if (lower == 'pt') {
      return 'PT';
    }
    return lower.toUpperCase();
  }

  @override
  Future<String> translate(
    String text, {
    required String from,
    required String to,
  }) async {
    final Uri uri = Uri.https(
      useFreeEndpoint ? 'api-free.deepl.com' : 'api.deepl.com',
      '/v2/translate',
    );
    final String body = await transport.postJson(
      uri,
      <String, dynamic>{
        'text': <String>[text],
        'target_lang': _code(to, target: true),
        if (from != 'auto') 'source_lang': _code(from, target: false),
      },
      headers: <String, String>{'Authorization': 'DeepL-Auth-Key $apiKey'},
    );
    final Object? decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      final Object? translations = decoded['translations'];
      if (translations is List && translations.isNotEmpty) {
        final Object? first = translations.first;
        if (first is Map<String, dynamic> && first['text'] is String) {
          return first['text'] as String;
        }
      }
    }
    throw const TranslationException('DeepL: empty translation');
  }
}

/// Google Cloud Translation v2 (paid key; distinct from the keyless fallback).
class GoogleCloudTranslateProvider implements TranslationProvider {
  GoogleCloudTranslateProvider({
    required this.transport,
    required this.apiKey,
  });

  final TranslationTransport transport;
  final String apiKey;

  @override
  TranslationProviderInfo get info => const TranslationProviderInfo(
        id: 'google-cloud',
        name: 'Google Cloud Translation',
        requiresKey: true,
      );

  @override
  Future<String> translate(
    String text, {
    required String from,
    required String to,
  }) async {
    final Uri uri = Uri.https(
      'translation.googleapis.com',
      '/language/translate/v2',
      <String, String>{'key': apiKey},
    );
    final String body = await transport.postJson(uri, <String, dynamic>{
      'q': text,
      'target': to,
      if (from != 'auto') 'source': from,
      'format': 'text',
    });
    final Object? decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      final Object? data = decoded['data'];
      if (data is Map<String, dynamic>) {
        final Object? translations = data['translations'];
        if (translations is List && translations.isNotEmpty) {
          final Object? first = translations.first;
          if (first is Map<String, dynamic> &&
              first['translatedText'] is String) {
            return first['translatedText'] as String;
          }
        }
      }
    }
    throw const TranslationException('Google Cloud: empty translation');
  }
}
