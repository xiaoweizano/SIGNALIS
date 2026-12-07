import '../../core/app_paths.dart';
import 'json_file_store.dart';

/// Persists the set of followed GitHub repositories by full name, independent
/// of the trending lists that get replaced on every refresh.
class GithubFollowStore {
  GithubFollowStore({JsonFileStore? store})
      : _store = store ?? defaultJsonStore('signalis-github-follows.json');

  final JsonFileStore _store;

  Future<Set<String>> load() async {
    if (!AppPaths.isDurable) {
      return <String>{};
    }
    final Map<String, dynamic> data = await _store.read();
    final Object? items = data['followed'];
    if (items is! List) {
      return <String>{};
    }
    return items.whereType<String>().toSet();
  }

  Future<void> save(Iterable<String> names) async {
    if (!AppPaths.isDurable) {
      return;
    }
    await _store.write(<String, dynamic>{
      'version': 1,
      'followed': names.toList()..sort(),
    });
  }
}
