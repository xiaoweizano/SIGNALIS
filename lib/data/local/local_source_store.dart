import '../../core/app_paths.dart';
import '../../models/feed_source.dart';
import 'json_file_store.dart';
import 'local_snapshot_store.dart';

/// Persists the subscription list (independent of the article snapshot).
class LocalSourceStore {
  LocalSourceStore({JsonFileStore? store})
      : _store = store ?? defaultJsonStore('signalis-sources.json');

  final JsonFileStore _store;

  Future<List<FeedSource>> load() async {
    if (!AppPaths.isDurable) {
      return <FeedSource>[];
    }
    final Map<String, dynamic> data = await _store.read();
    if (data['version'] != 1) {
      return <FeedSource>[];
    }
    final Object? items = data['sources'];
    if (items is! List) {
      return <FeedSource>[];
    }
    return items.whereType<Map<String, dynamic>>().map(sourceFromJson).toList();
  }

  Future<void> save(Iterable<FeedSource> sources) async {
    if (!AppPaths.isDurable) {
      return;
    }
    await _store.write(<String, dynamic>{
      'version': 1,
      'sources': sources.map(sourceToJson).toList(),
    });
  }
}
