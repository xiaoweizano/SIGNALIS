import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/data/local/json_file_store.dart';
import 'package:signalis/data/repositories/signalis_repository.dart';

void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('signalis_store_test_');
  });

  tearDown(() {
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
  });

  test('writes and reads JSON atomically', () async {
    final File file = File('${directory.path}/signalis.json');
    final JsonFileStore store = JsonFileStore(file);
    expect(await store.read(), isEmpty);

    await store.write(<String, dynamic>{
      'version': 1,
      'articles': <String>['a', 'b'],
    });

    final Map<String, dynamic> loaded = await store.read();
    expect(loaded['version'], 1);
    expect(loaded['articles'], <String>['a', 'b']);
    expect(File('${file.path}.tmp').existsSync(), isFalse);
  });

  test('quarantines corrupt JSON and returns an empty map', () async {
    final File file = File('${directory.path}/signalis.json');
    await file.writeAsString('{not-json');
    final JsonFileStore store = JsonFileStore(file);

    expect(await store.read(), isEmpty);
    final List<File> corrupt = directory
        .listSync()
        .whereType<File>()
        .where((File item) => item.path.contains('.corrupt-'))
        .toList();
    expect(corrupt, isNotEmpty);
  });

  test('in-memory repository exposes read-only collections', () {
    final InMemorySignalisRepository repository = InMemorySignalisRepository();
    expect(repository.articles(), isNotEmpty);
    expect(
      () => repository.articles().add(repository.articles().first),
      throwsUnsupportedError,
    );
  });

  test('concurrent writes never produce a corrupt file', () async {
    final File file = File('${directory.path}/concurrent.json');
    final JsonFileStore store = JsonFileStore(file);
    await Future.wait(<Future<void>>[
      for (int i = 0; i < 40; i++)
        store.write(<String, dynamic>{
          'i': i,
          'payload': List<String>.filled(200, 'x$i').join(','),
        }),
    ]);
    final Map<String, dynamic> loaded = await store.read();
    expect(loaded.containsKey('i'), isTrue);
    expect(loaded['payload'], isA<String>());
    expect((loaded['payload'] as String).split(',').length, 200);
    final List<String> leftovers = directory
        .listSync()
        .whereType<File>()
        .map((File f) => f.path)
        .where((String path) => path.endsWith('.tmp'))
        .toList();
    expect(leftovers, isEmpty);
  });
}
