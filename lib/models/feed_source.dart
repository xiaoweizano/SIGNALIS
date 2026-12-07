enum SourceKind { rss, atom, github, manual }

enum SourceHealth {
  online('在线', 'Online'),
  degraded('降级', 'Degraded'),
  offline('离线', 'Offline'),
  disabled('已停用', 'Disabled');

  const SourceHealth(this.label, this.labelEn);

  final String label;
  final String labelEn;

  String labelFor(String languageCode) =>
      languageCode == 'en' ? labelEn : label;
}

class FeedSource {
  const FeedSource({
    required this.id,
    required this.name,
    required this.url,
    required this.kind,
    required this.category,
    required this.enabled,
    required this.health,
    required this.lastFetchedAt,
    required this.articlesToday,
    this.error,
    this.etag,
    this.lastModified,
  });

  final String id;
  final String name;
  final String url;
  final SourceKind kind;
  final String category;
  final bool enabled;
  final SourceHealth health;
  final DateTime? lastFetchedAt;
  final int articlesToday;
  final String? error;

  /// Conditional-GET validators for incremental sync.
  final String? etag;
  final String? lastModified;

  FeedSource copyWith({
    bool? enabled,
    SourceHealth? health,
    DateTime? lastFetchedAt,
    int? articlesToday,
    String? error,
    String? etag,
    String? lastModified,
    String? name,
    String? category,
    bool clearError = false,
    bool clearValidators = false,
  }) {
    return FeedSource(
      id: id,
      name: name ?? this.name,
      url: url,
      kind: kind,
      category: category ?? this.category,
      enabled: enabled ?? this.enabled,
      health: health ?? this.health,
      lastFetchedAt: lastFetchedAt ?? this.lastFetchedAt,
      articlesToday: articlesToday ?? this.articlesToday,
      error: clearError ? null : (error ?? this.error),
      etag: clearValidators ? null : (etag ?? this.etag),
      lastModified:
          clearValidators ? null : (lastModified ?? this.lastModified),
    );
  }
}
