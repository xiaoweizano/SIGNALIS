import '../../core/app_paths.dart';
import '../../core/clock.dart';
import '../../data/local/json_file_store.dart';
import '../../models/briefing.dart';

/// Persists mirror briefings so archives survive restarts.
class BriefingRepository {
  BriefingRepository({JsonFileStore? store})
      : _store = store ?? defaultJsonStore('signalis-briefings.json');

  static const int _version = 1;
  final JsonFileStore _store;

  Future<List<Briefing>> load() async {
    final Map<String, dynamic> data = await _store.read();
    if (data['version'] != _version) {
      return <Briefing>[];
    }
    final Object? items = data['briefings'];
    if (items is! List) {
      return <Briefing>[];
    }
    return items
        .whereType<Map<String, dynamic>>()
        .map(_fromJson)
        .whereType<Briefing>()
        .toList()
      ..sort((Briefing a, Briefing b) => b.date.compareTo(a.date));
  }

  Future<void> save(Iterable<Briefing> briefings) async {
    if (!AppPaths.isDurable) {
      return;
    }
    await _store.write(<String, dynamic>{
      'version': _version,
      'savedAt': AppClock.now().toIso8601String(),
      'briefings': briefings.map(_toJson).toList(),
    });
  }

  Map<String, dynamic> _toJson(Briefing briefing) => <String, dynamic>{
        'id': briefing.id,
        'date': briefing.date.toIso8601String(),
        'kind': briefing.kind.name,
        'title': briefing.title,
        'markdown': briefing.markdown,
        'articleIds': briefing.articleIds,
        'status': briefing.status.name,
        'createdAt': briefing.createdAt.toIso8601String(),
      };

  Briefing? _fromJson(Map<String, dynamic> json) {
    final Object? id = json['id'];
    final Object? title = json['title'];
    final Object? markdown = json['markdown'];
    if (id is! String || title is! String || markdown is! String) {
      return null;
    }
    final DateTime? date = DateTime.tryParse(json['date'] as String? ?? '');
    if (date == null) {
      return null;
    }
    return Briefing(
      id: id,
      date: date,
      kind: BriefingKind.values.firstWhere(
        (BriefingKind value) => value.name == json['kind'],
        orElse: () => BriefingKind.ruleBased,
      ),
      title: title,
      markdown: markdown,
      articleIds: (json['articleIds'] as List<dynamic>? ?? <dynamic>[])
          .whereType<String>()
          .toList(),
      status: BriefingStatus.values.firstWhere(
        (BriefingStatus value) => value.name == json['status'],
        orElse: () => BriefingStatus.draft,
      ),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? date,
    );
  }
}
