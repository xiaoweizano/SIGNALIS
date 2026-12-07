import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/data/local/backup_service.dart';
import 'package:signalis/data/local/json_file_store.dart';

void main() {
  late Directory directory;
  late BackupService service;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('signalis_backup_test_');
    service = BackupService(
      storeFactory: (String name) =>
          JsonFileStore(File('${directory.path}/$name')),
    );
  });

  tearDown(() {
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
  });

  Future<void> seed() async {
    await JsonFileStore(File('${directory.path}/signalis-sources.json'))
        .write(<String, dynamic>{
      'version': 1,
      'sources': <String>['a']
    });
    await JsonFileStore(File('${directory.path}/signalis-library.json'))
        .write(<String, dynamic>{
      'favorites': <String>['x']
    });
  }

  test('collect gathers only non-empty known files', () async {
    await seed();
    final List<BackupEntry> entries = await service.collect();
    expect(
        entries.map((BackupEntry e) => e.name),
        containsAll(
            <String>['signalis-sources.json', 'signalis-library.json']));
    expect(entries, hasLength(2));
  });

  test('export then parse round-trips all entries', () async {
    await seed();
    final List<BackupEntry> entries = await service.collect();
    final String text = service.toJsonString(entries);

    final Map<String, dynamic> decoded =
        jsonDecode(text) as Map<String, dynamic>;
    expect(decoded['format'], BackupService.format);
    expect(decoded['version'], BackupService.version);

    final List<BackupEntry>? parsed = service.parse(text);
    expect(parsed, isNotNull);
    expect(parsed!.length, 2);
  });

  test('rejects foreign or malformed payloads', () {
    expect(service.parse('not json'), isNull);
    expect(service.parse('{"format":"other","files":[]}'), isNull);
    expect(service.parse('{"format":"signalis-backup"}'), isNull);
    expect(
      service.parse(
          '{"format":"signalis-backup","files":[{"name":"unknown.json","json":{}}]}'),
      isNull,
      reason: 'unknown file names are dropped and leave nothing to restore',
    );
  });

  test('restore writes the entries back', () async {
    await seed();
    final List<BackupEntry> entries = await service.collect();
    final String text = service.toJsonString(entries);

    // Wipe and restore.
    directory.deleteSync(recursive: true);
    directory.createSync();
    final int restored = await service.restore(service.parse(text)!);
    expect(restored, 2);

    final Map<String, dynamic> sources =
        await JsonFileStore(File('${directory.path}/signalis-sources.json'))
            .read();
    expect((sources['sources'] as List<dynamic>).single, 'a');
  });

  test('describe summarises size without leaking paths', () async {
    await seed();
    final List<BackupEntry> entries = await service.collect();
    expect(service.describe(entries), contains('2 files'));
  });
}
