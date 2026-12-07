import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:signalis/core/app_paths.dart';

/// Small SDK-only JSON persistence primitive used by Phase 0 repositories.
/// A SQLite implementation can replace it later behind repository interfaces.
///
/// Writes are serialised per absolute path and use a unique temporary file, so
/// concurrent saves (e.g. library state + snapshot) cannot interleave into a
/// truncated file.
class JsonFileStore {
  JsonFileStore(this.file);

  final File file;

  static final Map<String, Future<void>> _writeChains =
      <String, Future<void>>{};
  static int _tempCounter = 0;

  String get _key => file.absolute.path;

  Future<Map<String, dynamic>> read() async {
    // Wait for any in-flight write to settle before reading.
    await (_writeChains[_key] ?? Future<void>.value());
    if (!await file.exists()) {
      return <String, dynamic>{};
    }
    try {
      final String text = await file.readAsString();
      if (text.trim().isEmpty) {
        return <String, dynamic>{};
      }
      final Object? decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      throw const FormatException('root value is not an object');
    } on FormatException {
      await _quarantineCorruptFile();
      return <String, dynamic>{};
    }
  }

  Future<void> write(Map<String, dynamic> data) {
    final Future<void> previous = _writeChains[_key] ?? Future<void>.value();
    final Future<void> next = previous.then((_) => _writeOnce(data));
    _writeChains[_key] = next.whenComplete(() {
      if (identical(_writeChains[_key], next)) {
        _writeChains.remove(_key);
      }
    });
    return next;
  }

  Future<void> _writeOnce(Map<String, dynamic> data) async {
    await file.parent.create(recursive: true);
    final String unique = '${DateTime.now().microsecondsSinceEpoch}'
        '-${_tempCounter++}-$pid';
    final File temp = File('${file.path}.$unique.tmp');
    await temp.writeAsString(jsonEncode(data), flush: true);
    try {
      await _renameWithRetry(temp, file);
    } catch (error) {
      // Never leave orphaned temp files behind on failure.
      try {
        if (await temp.exists()) {
          await temp.delete();
        }
      } on FileSystemException {
        // Ignore cleanup failures.
      }
      rethrow;
    }
  }

  /// Endpoint security can hold a brief lock on freshly written files; retry
  /// before giving up.
  Future<void> _renameWithRetry(
    File temp,
    File target, {
    int attempts = 8,
  }) async {
    for (int attempt = 0; attempt < attempts; attempt++) {
      try {
        // rename() replaces atomically on POSIX; on Windows the target must be
        // removed first, which is safe because writes are serialised per path.
        if (Platform.isWindows && await target.exists()) {
          await target.delete();
        }
        await temp.rename(target.path);
        return;
      } on FileSystemException {
        if (attempt == attempts - 1) {
          rethrow;
        }
        await Future<void>.delayed(
          Duration(milliseconds: 40 * (attempt + 1)),
        );
      }
    }
  }

  /// Removes leftover `*.tmp` files from earlier interrupted writes.
  static Future<void> cleanupOrphanTempFiles(Directory directory) async {
    if (!await directory.exists()) {
      return;
    }
    await for (final FileSystemEntity entity in directory.list()) {
      if (entity is File && entity.path.endsWith('.tmp')) {
        try {
          await entity.delete();
        } on FileSystemException {
          // Locked; skip.
        }
      }
    }
  }

  Future<void> _quarantineCorruptFile() async {
    if (!await file.exists()) {
      return;
    }
    final String stamp = DateTime.now().microsecondsSinceEpoch.toString();
    try {
      await file.rename('${file.path}.corrupt-$stamp');
    } on FileSystemException {
      // If the file is locked, leave it; a later read will retry.
    }
  }
}

JsonFileStore defaultJsonStore(String fileName) {
  return JsonFileStore(File('${AppPaths.dataDirectory.path}/$fileName'));
}
