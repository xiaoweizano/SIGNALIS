import '../../models/repo.dart';
import 'github_client.dart';

/// Records daily star counts per repo and derives 7-day growth.
class StarSnapshotStore {
  StarSnapshotStore({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Map<String, List<RepoSnapshot>> _snapshots =
      <String, List<RepoSnapshot>>{};

  static const int _maxPoints = 30;

  /// Records today's counts; repeated calls on the same day replace the entry.
  void record(Iterable<Repo> repos) {
    final DateTime now = _clock();
    final String day = _dayKey(now);
    for (final Repo repo in repos) {
      final List<RepoSnapshot> points =
          _snapshots.putIfAbsent(repo.id, () => <RepoSnapshot>[]);
      points.removeWhere((RepoSnapshot point) => point.day == day);
      points.add(RepoSnapshot(day: day, stars: repo.stars, forks: repo.forks));
      points.sort((RepoSnapshot a, RepoSnapshot b) => a.day.compareTo(b.day));
      if (points.length > _maxPoints) {
        points.removeRange(0, points.length - _maxPoints);
      }
    }
  }

  List<RepoSnapshot> history(String repoId) => List<RepoSnapshot>.unmodifiable(
      _snapshots[repoId] ?? const <RepoSnapshot>[]);

  /// Percentage growth over the trailing [days] window, or null with < 2 points.
  double? growthPercent(String repoId, {int days = 7}) {
    final List<RepoSnapshot> points = _snapshots[repoId] ?? <RepoSnapshot>[];
    if (points.length < 2) {
      return null;
    }
    final RepoSnapshot latest = points.last;
    RepoSnapshot? baseline;
    for (final RepoSnapshot point in points) {
      if (_daysBetween(point.day, latest.day) <= days) {
        baseline = point;
        break;
      }
    }
    baseline ??= points.first;
    if (baseline.stars <= 0 || identical(baseline, latest)) {
      return null;
    }
    return ((latest.stars - baseline.stars) / baseline.stars) * 100;
  }

  List<double> sparkline(String repoId) =>
      _snapshots[repoId]
          ?.map((RepoSnapshot p) => p.stars.toDouble())
          .toList() ??
      const <double>[];

  /// Enriches repos with recorded history and computed growth.
  List<Repo> enrich(Iterable<Repo> repos) {
    return repos.map((Repo repo) {
      final List<RepoSnapshot> points = _snapshots[repo.id] ?? <RepoSnapshot>[];
      if (points.isEmpty) {
        return repo;
      }
      final double? growth = growthPercent(repo.id);
      return Repo(
        id: repo.id,
        fullName: repo.fullName,
        description: repo.description,
        url: repo.url,
        language: repo.language,
        topics: repo.topics,
        stars: repo.stars,
        forks: repo.forks,
        growthPercent: growth ?? repo.growthPercent,
        followed: repo.followed,
        starHistory:
            points.map((RepoSnapshot p) => p.stars.toDouble()).toList(),
        starsPerDay: repo.starsPerDay,
      );
    }).toList();
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        for (final MapEntry<String, List<RepoSnapshot>> entry
            in _snapshots.entries)
          entry.key:
              entry.value.map((RepoSnapshot point) => point.toJson()).toList(),
      };

  void loadJson(Map<String, dynamic> json) {
    for (final MapEntry<String, dynamic> entry in json.entries) {
      final Object? points = entry.value;
      if (points is List) {
        _snapshots[entry.key] = points
            .whereType<Map<String, dynamic>>()
            .map(RepoSnapshot.fromJson)
            .toList()
          ..sort((RepoSnapshot a, RepoSnapshot b) => a.day.compareTo(b.day));
      }
    }
  }

  String _dayKey(DateTime time) =>
      '${time.year.toString().padLeft(4, '0')}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';

  int _daysBetween(String a, String b) {
    final DateTime first = DateTime.parse(a);
    final DateTime second = DateTime.parse(b);
    return second.difference(first).inDays.abs();
  }
}

class RepoSnapshot {
  const RepoSnapshot({
    required this.day,
    required this.stars,
    required this.forks,
  });

  final String day;
  final int stars;
  final int forks;

  Map<String, dynamic> toJson() =>
      <String, dynamic>{'day': day, 'stars': stars, 'forks': forks};

  factory RepoSnapshot.fromJson(Map<String, dynamic> json) => RepoSnapshot(
        day: json['day'] as String? ?? '',
        stars: (json['stars'] as num?)?.toInt() ?? 0,
        forks: (json['forks'] as num?)?.toInt() ?? 0,
      );
}

/// Aggregates GitHub discovery + snapshot history for the UI layer.
class GitHubRadar {
  GitHubRadar({
    required this.client,
    StarSnapshotStore? snapshots,
  }) : snapshots = snapshots ?? StarSnapshotStore();

  final GitHubClient client;
  final StarSnapshotStore snapshots;

  Future<RadarResult> load({String? language}) async {
    try {
      final List<Repo> trending = await client.trending(language: language);
      snapshots.record(trending);
      final List<Repo> fresh = await client.fresh();
      snapshots.record(fresh);
      return RadarResult(
        trending: snapshots.enrich(trending),
        fresh: snapshots.enrich(fresh),
      );
    } on GitHubException catch (error) {
      return RadarResult(
          trending: const <Repo>[],
          fresh: const <Repo>[],
          error: error.message);
    }
  }
}

class RadarResult {
  const RadarResult({
    required this.trending,
    required this.fresh,
    this.error,
  });

  final List<Repo> trending;
  final List<Repo> fresh;
  final String? error;

  bool get succeeded => error == null;
  bool get isEmpty => trending.isEmpty && fresh.isEmpty;
}
