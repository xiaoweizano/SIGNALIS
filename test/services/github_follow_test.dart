import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/data/local/github_follow_store.dart';
import 'package:signalis/data/local/json_file_store.dart';
import 'package:signalis/models/repo.dart';

void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('signalis_follow_test_');
  });

  tearDown(() {
    if (directory.existsSync()) {
      directory.deleteSync(recursive: true);
    }
  });

  test('follow store persists followed repository names', () async {
    final GithubFollowStore store = GithubFollowStore(
      store: JsonFileStore(File('${directory.path}/follows.json')),
    );
    expect(await store.load(), isEmpty);

    await store.save(<String>['huggingface/transformers', 'ollama/ollama']);
    final Set<String> loaded = await store.load();
    expect(loaded, <String>{'huggingface/transformers', 'ollama/ollama'});

    await store.save(<String>['ollama/ollama']);
    expect(await store.load(), <String>{'ollama/ollama'});
  });

  test('follow state is restored onto fresh repos', () async {
    final GithubFollowStore store = GithubFollowStore(
      store: JsonFileStore(File('${directory.path}/follows.json')),
    );
    await store.save(<String>['acme/rocket']);
    final Set<String> followed = await store.load();
    final Repo repo = _repo('acme/rocket');
    expect(followed.contains(repo.fullName), isTrue);
  });
}

Repo _repo(String name) => Repo(
      id: name,
      fullName: name,
      description: 'demo',
      url: 'https://github.com/$name',
      language: 'Go',
      topics: const <String>[],
      stars: 100,
      forks: 10,
      growthPercent: 0,
      followed: false,
      starHistory: const <double>[],
    );
