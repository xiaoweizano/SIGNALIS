/// One failed or degraded feed sync, kept so the user can see history and
/// retry individual sources.
class SyncFailure {
  const SyncFailure({
    required this.sourceId,
    required this.sourceName,
    required this.message,
    required this.at,
    this.retryCount = 0,
  });

  final String sourceId;
  final String sourceName;
  final String message;
  final DateTime at;
  final int retryCount;

  SyncFailure copyWith({DateTime? at, int? retryCount, String? message}) =>
      SyncFailure(
        sourceId: sourceId,
        sourceName: sourceName,
        message: message ?? this.message,
        at: at ?? this.at,
        retryCount: retryCount ?? this.retryCount,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'sourceId': sourceId,
        'sourceName': sourceName,
        'message': message,
        'at': at.toIso8601String(),
        'retryCount': retryCount,
      };

  factory SyncFailure.fromJson(Map<String, dynamic> json) => SyncFailure(
        sourceId: json['sourceId'] as String? ?? '',
        sourceName: json['sourceName'] as String? ?? '',
        message: json['message'] as String? ?? '',
        at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.now(),
        retryCount: (json['retryCount'] as num?)?.toInt() ?? 0,
      );

  String summary(String languageCode) {
    final String retries = retryCount > 0
        ? (languageCode == 'en'
            ? ' · ${retryCount} retries'
            : ' · 重试 $retryCount 次')
        : '';
    return '$sourceName: $message$retries';
  }
}

/// Bounded, de-duplicated log of sync failures (newest first).
class SyncFailureLog {
  SyncFailureLog({this.maxEntries = 20});

  final int maxEntries;
  final List<SyncFailure> _entries = <SyncFailure>[];

  List<SyncFailure> get entries => List<SyncFailure>.unmodifiable(_entries);

  bool get isEmpty => _entries.isEmpty;

  int get length => _entries.length;

  /// Records a failure, keeping only the latest entry per source.
  void record(String sourceId, String sourceName, String message, DateTime at) {
    final int existing = _entries.indexWhere(
      (SyncFailure failure) => failure.sourceId == sourceId,
    );
    int retries = 0;
    if (existing >= 0) {
      retries = _entries[existing].retryCount;
      _entries.removeAt(existing);
    }
    _entries.insert(
      0,
      SyncFailure(
        sourceId: sourceId,
        sourceName: sourceName,
        message: message,
        at: at,
        retryCount: retries,
      ),
    );
    if (_entries.length > maxEntries) {
      _entries.removeRange(maxEntries, _entries.length);
    }
  }

  /// Notes a retry attempt against a source without clearing the failure yet.
  void noteRetry(String sourceId, DateTime at) {
    final int index = _entries.indexWhere(
      (SyncFailure failure) => failure.sourceId == sourceId,
    );
    if (index < 0) {
      return;
    }
    _entries[index] = _entries[index].copyWith(
      at: at,
      retryCount: _entries[index].retryCount + 1,
    );
  }

  /// Clears the failure for a source after a successful sync.
  void clear(String sourceId) {
    _entries.removeWhere((SyncFailure failure) => failure.sourceId == sourceId);
  }

  void clearAll() => _entries.clear();

  /// Sources whose most recent attempt still failed.
  Set<String> get failingSourceIds =>
      _entries.map((SyncFailure failure) => failure.sourceId).toSet();

  Map<String, dynamic> toJson() => <String, dynamic>{
        'version': 1,
        'failures':
            _entries.map((SyncFailure failure) => failure.toJson()).toList(),
      };

  void loadJson(Map<String, dynamic> json) {
    final Object? items = json['failures'];
    if (items is! List) {
      return;
    }
    _entries
      ..clear()
      ..addAll(
        items
            .whereType<Map<String, dynamic>>()
            .map(SyncFailure.fromJson)
            .take(maxEntries),
      );
  }
}

/// Localised heading used by the settings panel.
String syncFailuresTitle(String languageCode) =>
    languageCode == 'en' ? 'Sync failures' : '同步失败';

/// Localised retry label.
String retryLabel(String languageCode) => languageCode == 'en' ? 'Retry' : '重试';

/// Localised clear label.
String clearAllLabel(String languageCode) =>
    languageCode == 'en' ? 'Clear all' : '清空';
