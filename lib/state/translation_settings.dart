import '../data/local/json_file_store.dart';
import '../services/translate/translation_support.dart';

/// Translation preferences. API keys and endpoints are held by the secure key
/// store; only metadata lives here.
class TranslationSettings {
  const TranslationSettings({
    this.providerId = 'mymemory',
    this.targetLanguage = 'zh',
    this.autoTranslate = false,
    this.endpoint = '',
    this.configured = false,
    this.lastError,
  });

  final String providerId;
  final String targetLanguage;
  final bool autoTranslate;
  final String endpoint;
  final bool configured;
  final String? lastError;

  TranslationSettings copyWith({
    String? providerId,
    String? targetLanguage,
    bool? autoTranslate,
    String? endpoint,
    bool? configured,
    String? lastError,
    bool clearError = false,
  }) {
    return TranslationSettings(
      providerId: providerId ?? this.providerId,
      targetLanguage: targetLanguage ?? this.targetLanguage,
      autoTranslate: autoTranslate ?? this.autoTranslate,
      endpoint: endpoint ?? this.endpoint,
      configured: configured ?? this.configured,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

/// Simple translation cache file persisted next to the article snapshot.
class TranslationCacheFile {
  const TranslationCacheFile(this.store);

  final JsonFileStore store;

  Future<void> load(TranslationCache cache) async {
    final Map<String, dynamic> data = await store.read();
    if (data.isNotEmpty) {
      cache.loadJson(data);
    }
  }

  Future<void> save(TranslationCache cache) async {
    await store.write(cache.toJson());
  }
}
