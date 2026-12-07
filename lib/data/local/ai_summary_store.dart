import '../../core/app_paths.dart';
import '../../services/ai/ai_engine.dart';
import 'json_file_store.dart';

/// Caches AI summaries on disk so they are not re-requested after a restart.
class AiSummaryStore {
  AiSummaryStore({JsonFileStore? store})
      : _store = store ?? defaultJsonStore('signalis-ai-summaries.json');

  final JsonFileStore _store;
  static const int _maxEntries = 300;

  Future<Map<String, AiSummary>> load() async {
    if (!AppPaths.isDurable) {
      return <String, AiSummary>{};
    }
    final Map<String, dynamic> data = await _store.read();
    final Object? items = data['summaries'];
    if (items is! Map<String, dynamic>) {
      return <String, AiSummary>{};
    }
    final Map<String, AiSummary> result = <String, AiSummary>{};
    for (final MapEntry<String, dynamic> entry in items.entries) {
      final Object? value = entry.value;
      if (value is! Map<String, dynamic>) {
        continue;
      }
      final Object? summary = value['summary'];
      if (summary is! String || summary.isEmpty) {
        continue;
      }
      result[entry.key] = AiSummary(
        articleId: entry.key,
        summary: summary,
        provider: value['provider'] as String? ?? '未知',
        fromCache: false,
      );
    }
    return result;
  }

  Future<void> save(Map<String, AiSummary> summaries) async {
    if (!AppPaths.isDurable) {
      return;
    }
    final List<MapEntry<String, AiSummary>> entries = summaries.entries.toList()
      ..sort((MapEntry<String, AiSummary> a, MapEntry<String, AiSummary> b) =>
          a.key.compareTo(b.key));
    final List<MapEntry<String, AiSummary>> kept = entries.length <= _maxEntries
        ? entries
        : entries.sublist(entries.length - _maxEntries);
    await _store.write(<String, dynamic>{
      'version': 1,
      'summaries': <String, dynamic>{
        for (final MapEntry<String, AiSummary> entry in kept)
          entry.key: <String, dynamic>{
            'summary': entry.value.summary,
            'provider': entry.value.provider,
          },
      },
    });
  }
}
