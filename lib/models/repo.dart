class Repo {
  const Repo({
    required this.id,
    required this.fullName,
    required this.description,
    required this.url,
    required this.language,
    required this.topics,
    required this.stars,
    required this.forks,
    required this.growthPercent,
    required this.followed,
    required this.starHistory,
    this.starsPerDay = 0,
  });

  final String id;
  final String fullName;
  final String description;
  final String url;
  final String language;
  final List<String> topics;
  final int stars;
  final int forks;

  /// Growth over the current radar window, e.g. 18.4 for +18.4%.
  final double growthPercent;
  final bool followed;

  /// Daily star counts, oldest first (from snapshots when available).
  final List<double> starHistory;

  /// Average stars gained per day since creation (new repos only, else 0).
  final double starsPerDay;

  String get owner => fullName.split('/').first;

  Repo copyWith({bool? followed}) {
    return Repo(
      id: id,
      fullName: fullName,
      description: description,
      url: url,
      language: language,
      topics: topics,
      stars: stars,
      forks: forks,
      growthPercent: growthPercent,
      followed: followed ?? this.followed,
      starHistory: starHistory,
      starsPerDay: starsPerDay,
    );
  }
}
