import 'dart:async';

import 'translation_providers.dart';
import 'translation_support.dart';
import 'translation_transport.dart';

/// Converts a full article into bilingual segments (original + translation).
class BilingualDocument {
  const BilingualDocument({
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.segments,
    required this.fromCache,
    required this.missingKey,
    this.error,
  });

  final String sourceLanguage;
  final String targetLanguage;
  final List<BilingualSegment> segments;
  final int fromCache;
  final bool missingKey;
  final String? error;

  double get progress => segments.isEmpty
      ? 0
      : segments.where((BilingualSegment s) => s.translated.isNotEmpty).length /
          segments.length;
}

class BilingualSegment {
  const BilingualSegment({
    required this.original,
    required this.translated,
    required this.cached,
  });

  final String original;
  final String translated;
  final bool cached;

  BilingualSegment copyWith({String? translated, bool? cached}) =>
      BilingualSegment(
        original: original,
        translated: translated ?? this.translated,
        cached: cached ?? this.cached,
      );
}

/// Serial queue with concurrency 1 to be polite to free translation APIs.
class TranslationQueue {
  Future<void> _tail = Future<void>.value();

  Future<T> add<T>(Future<T> Function() task) {
    final Completer<T> completer = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        completer.complete(await task());
      } catch (error, stack) {
        completer.completeError(error, stack);
      }
    });
    return completer.future;
  }
}

/// Orchestrates detection → segmentation → cache → provider → cache write.
class TranslationEngine {
  TranslationEngine({
    required this.provider,
    this.detector = const LanguageDetector(),
    this.segmenter = const TextSegmenter(),
    TranslationCache? cache,
    this.retries = 2,
  }) : cache = cache ?? TranslationCache();

  final TranslationProvider provider;
  final LanguageDetector detector;
  final TextSegmenter segmenter;
  final TranslationCache cache;
  final int retries;
  final TranslationQueue _queue = TranslationQueue();
  bool _hasCredentials = true;

  set hasCredentials(bool value) => _hasCredentials = value;

  TranslationProviderInfo get providerInfo => provider.info;

  Future<BilingualDocument> translateArticle({
    required String text,
    required String targetLanguage,
    String? sourceLanguage,
  }) async {
    if (!_hasCredentials) {
      final String from = sourceLanguage ?? detector.detect(text);
      return BilingualDocument(
        sourceLanguage: from,
        targetLanguage: targetLanguage,
        segments: segmenter
            .split(text)
            .map((String part) => BilingualSegment(
                  original: part,
                  translated: '',
                  cached: false,
                ))
            .toList(),
        fromCache: 0,
        missingKey: true,
        error: '缺少 ${provider.info.name} 的密钥或端点',
      );
    }
    final String from = sourceLanguage ?? detector.detect(text);
    if (from == targetLanguage) {
      final List<String> parts = segmenter.split(text);
      return BilingualDocument(
        sourceLanguage: from,
        targetLanguage: targetLanguage,
        segments: parts
            .map((String part) =>
                BilingualSegment(original: part, translated: '', cached: false))
            .toList(),
        fromCache: 0,
        missingKey: false,
      );
    }
    final List<String> parts = segmenter.split(text);
    final List<BilingualSegment> segments = <BilingualSegment>[];
    int cachedCount = 0;
    String? error;
    for (final String part in parts) {
      final String key = TranslationCache.key(
        provider: provider.info.id,
        from: from,
        to: targetLanguage,
        text: part,
      );
      final String? cached = cache.get(key);
      if (cached != null) {
        cachedCount++;
        segments.add(
          BilingualSegment(original: part, translated: cached, cached: true),
        );
        continue;
      }
      if (error != null) {
        segments.add(
            BilingualSegment(original: part, translated: '', cached: false));
        continue;
      }
      try {
        final String translated = await _queue.add(
          () => _translateWithRetry(part, from, targetLanguage),
        );
        cache.put(key, translated);
        segments.add(BilingualSegment(
          original: part,
          translated: translated,
          cached: false,
        ));
      } catch (caught) {
        error = caught.toString();
        segments.add(
          BilingualSegment(original: part, translated: '', cached: false),
        );
      }
    }
    return BilingualDocument(
      sourceLanguage: from,
      targetLanguage: targetLanguage,
      segments: segments,
      fromCache: cachedCount,
      missingKey: !_hasCredentials,
      error: error,
    );
  }

  Future<String> _translateWithRetry(
    String text,
    String from,
    String to,
  ) async {
    Object? lastError;
    for (int attempt = 0; attempt <= retries; attempt++) {
      try {
        return await provider.translate(text, from: from, to: to);
      } catch (error) {
        lastError = error;
        if (attempt < retries) {
          await Future<void>.delayed(
              Duration(milliseconds: 500 * (attempt + 1)));
        }
      }
    }
    throw TranslationException('translation failed: $lastError');
  }
}
