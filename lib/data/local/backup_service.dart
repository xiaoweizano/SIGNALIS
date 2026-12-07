import 'dart:convert';
import 'dart:io';

import '../../core/app_paths.dart';
import '../../core/clock.dart';
import '../../core/sensitive.dart';
import 'json_file_store.dart';

/// One data file bundled into an all-in-one backup.
class BackupEntry {
  const BackupEntry({required this.name, required this.json});

  final String name;
  final Map<String, dynamic> json;
}

/// Aggregates every persisted store into a single portable JSON file so the
/// whole app state can be moved between machines.
class BackupService {
  BackupService({JsonFileStore Function(String name)? storeFactory})
      : _store = storeFactory ?? defaultJsonStore;

  /// Data files that make up a full backup, in a stable order.
  static const List<String> dataFiles = <String>[
    'signalis-cache.json',
    'signalis-sources.json',
    'signalis-briefings.json',
    'signalis-github-follows.json',
    'signalis-ai-summaries.json',
    'signalis-library.json',
    'signalis-settings.json',
    'signalis-translations.json',
    'signalis-sync-failures.json',
  ];

  /// Secrets are intentionally excluded: they live in DPAPI and must be
  /// re-entered on the target machine.
  static const String format = 'signalis-backup';
  static const int version = 1;

  final JsonFileStore Function(String name) _store;

  Future<List<BackupEntry>> collect() async {
    final List<BackupEntry> entries = <BackupEntry>[];
    for (final String name in dataFiles) {
      final Map<String, dynamic> json = await _store(name).read();
      if (json.isNotEmpty) {
        entries.add(BackupEntry(name: name, json: json));
      }
    }
    return entries;
  }

  /// Writes a backup to `exports/signalis-backup-<stamp>.json`; returns path.
  Future<String> exportToFile() async {
    final List<BackupEntry> entries = await collect();
    final Directory dir = Directory('${AppPaths.dataDirectory.path}/exports');
    await dir.create(recursive: true);
    final DateTime now = AppClock.now();
    final String stamp = '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}'
        '-${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}';
    final File file = File('${dir.path}/signalis-backup-$stamp.json');
    await file.writeAsString(toJsonString(entries), flush: true);
    return file.path;
  }

  String toJsonString(List<BackupEntry> entries) {
    return const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'format': format,
      'version': version,
      'exportedAt': AppClock.now().toIso8601String(),
      'app': 'SIGNALIS',
      'files': <Map<String, dynamic>>[
        for (final BackupEntry entry in entries)
          <String, dynamic>{'name': entry.name, 'json': entry.json},
      ],
    });
  }

  /// Validates and returns parsed entries, or null if the payload is not a
  /// SIGNALIS backup.
  List<BackupEntry>? parse(String text) {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, dynamic> || decoded['format'] != format) {
      return null;
    }
    final Object? files = decoded['files'];
    if (files is! List) {
      return null;
    }
    final List<BackupEntry> entries = <BackupEntry>[];
    for (final Object? item in files) {
      if (item is! Map<String, dynamic>) {
        continue;
      }
      final Object? name = item['name'];
      final Object? json = item['json'];
      // Only restore files this build knows about.
      if (name is String &&
          json is Map<String, dynamic> &&
          dataFiles.contains(name)) {
        entries.add(BackupEntry(name: name, json: json));
      }
    }
    return entries.isEmpty ? null : entries;
  }

  /// Restores every entry, writing atomically via serialised JSON stores.
  Future<int> restore(List<BackupEntry> entries) async {
    int restored = 0;
    for (final BackupEntry entry in entries) {
      try {
        await _store(entry.name).write(entry.json);
        restored++;
      } catch (_) {
        // Skip unreadable entries; the caller reports how many succeeded.
      }
    }
    return restored;
  }

  /// Convenience used by error messages / previews.
  String describe(List<BackupEntry> entries) {
    final int total = entries.fold<int>(
      0,
      (int sum, BackupEntry entry) =>
          sum + const JsonEncoder().convert(entry.json).length,
    );
    return Sensitive.safe('${entries.length} files · $total bytes');
  }
}
