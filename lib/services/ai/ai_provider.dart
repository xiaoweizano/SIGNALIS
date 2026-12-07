import 'dart:convert';

import '../translate/translation_transport.dart';

/// Provider abstraction for the AI engine (summaries, event clustering,
/// trend analysis, recommendations). Default implementation targets any
/// OpenAI-compatible `/chat/completions` endpoint.
abstract interface class AiProvider {
  AiProviderInfo get info;

  Future<String> complete({
    required String systemPrompt,
    required String userPrompt,
    double temperature,
  });
}

class AiProviderInfo {
  const AiProviderInfo({
    required this.id,
    required this.name,
    required this.requiresKey,
    required this.requiresEndpoint,
    this.model = 'gpt-4o-mini',
  });

  final String id;
  final String name;
  final bool requiresKey;
  final bool requiresEndpoint;
  final String model;
}

class OpenAiCompatibleAiProvider implements AiProvider {
  OpenAiCompatibleAiProvider({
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
  AiProviderInfo get info => AiProviderInfo(
        id: 'openai-compatible',
        name: 'OpenAI 兼容接口',
        requiresKey: true,
        requiresEndpoint: true,
        model: model,
      );

  @override
  Future<String> complete({
    required String systemPrompt,
    required String userPrompt,
    double temperature = 0.3,
  }) async {
    final Uri uri = Uri.parse(
      '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/chat/completions',
    );
    final String body = await transport.postJson(
      uri,
      <String, dynamic>{
        'model': model,
        'temperature': temperature,
        'messages': <Map<String, String>>[
          <String, String>{'role': 'system', 'content': systemPrompt},
          <String, String>{'role': 'user', 'content': userPrompt},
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
    throw const AiException('AI 响应格式异常');
  }
}

/// Offline fallback used when no provider/key is configured: produces a
/// deterministic extractive digest so the UI still works.
class ExtractiveAiProvider implements AiProvider {
  const ExtractiveAiProvider();

  @override
  AiProviderInfo get info => const AiProviderInfo(
        id: 'extractive',
        name: '本地抽取式摘要（无需密钥）',
        requiresKey: false,
        requiresEndpoint: false,
      );

  @override
  Future<String> complete({
    required String systemPrompt,
    required String userPrompt,
    double temperature = 0,
  }) async {
    final List<String> sentences = userPrompt
        .split(RegExp(r'(?<=[。！？.!?])\s*|\n+'))
        .map((String s) => s.trim())
        .where((String s) => s.length >= 12)
        .toList();
    final List<String> picked = sentences.take(6).toList();
    return '${picked.map((String s) => '- $s').join('\n')}';
  }
}

class AiException implements Exception {
  const AiException(this.message);

  final String message;

  @override
  String toString() => 'AiException: $message';
}
