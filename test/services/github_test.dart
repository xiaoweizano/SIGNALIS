import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/models/repo.dart';
import 'package:signalis/services/github/github_client.dart';
import 'package:signalis/services/github/star_snapshots.dart';
import 'package:signalis/services/net/fetch_client.dart';

class _GitHubFetcher implements HttpFetcher {
  _GitHubFetcher({this.statusCode = 200});

  final int statusCode;
  int calls = 0;
  Map<String, String>? lastHeaders;
  Uri? lastUri;

  @override
  Future<FetchResult> get(
    Uri uri, {
    String? etag,
    String? lastModified,
    Map<String, String> headers = const <String, String>{},
  }) async {
    calls++;
    lastUri = uri;
    lastHeaders = headers;
    if (statusCode != 200) {
      return FetchResult(statusCode: statusCode, body: '');
    }
    if (uri.path.contains('/search/repositories')) {
      return FetchResult(
        statusCode: 200,
        body: jsonEncode(<String, dynamic>{
          'items': <Map<String, dynamic>>[
            _repoJson('acme/rocket', 1200, 'Go'),
            _repoJson('acme/nebula', 640, 'Rust'),
          ],
        }),
      );
    }
    return FetchResult(
      statusCode: 200,
      body: jsonEncode(_repoJson('acme/rocket', 1200, 'Go')),
    );
  }

  Map<String, dynamic> _repoJson(String name, int stars, String language) {
    return <String, dynamic>{
      'full_name': name,
      'description': 'Demo repo',
      'html_url': 'https://github.com/$name',
      'language': language,
      'topics': <String>['ai', 'tools'],
      'stargazers_count': stars,
      'forks_count': stars ~/ 10,
      'created_at': DateTime.now()
          .subtract(const Duration(days: 5))
          .toUtc()
          .toIso8601String(),
    };
  }
}

void main() {
  test('trending queries GitHub search with token header', () async {
    final _GitHubFetcher fetcher = _GitHubFetcher();
    final GitHubClient client = GitHubClient(fetcher: fetcher, token: 'ghp_x');
    final List<Repo> repos = await client.trending(limit: 10);
    expect(repos, hasLength(2));
    expect(repos.first.fullName, 'acme/rocket');
    expect(repos.first.stars, 1200);
    expect(repos.first.starsPerDay, greaterThan(0));
    expect(fetcher.lastHeaders!['Authorization'], 'Bearer ghp_x');
    expect(fetcher.lastUri!.queryParameters['sort'], 'stars');
    expect(fetcher.lastUri!.queryParameters['q'], contains('created:>='));
  });

  test('rate limit surfaces a helpful error', () async {
    final GitHubClient client = GitHubClient(
      fetcher: _GitHubFetcher(statusCode: 403),
    );
    await expectLater(client.trending(), throwsA(isA<GitHubException>()));
  });

  test('snapshot store computes growth from recorded days', () {
    final DateTime day1 = DateTime(2026, 12, 1);
    final DateTime day8 = DateTime(2026, 12, 8);
    DateTime now = day1;
    final StarSnapshotStore store = StarSnapshotStore(clock: () => now);
    store.record(<Repo>[_repo('a/b', 100)]);
    now = day8;
    store.record(<Repo>[_repo('a/b', 160)]);

    expect(store.history('a/b'), hasLength(2));
    expect(store.growthPercent('a/b'), closeTo(60, 0.001));
    expect(store.sparkline('a/b'), <double>[100, 160]);

    final List<Repo> enriched = store.enrich(<Repo>[_repo('a/b', 160)]);
    expect(enriched.single.growthPercent, closeTo(60, 0.001));
    expect(enriched.single.starHistory, <double>[100, 160]);
  });

  test('snapshot store round-trips JSON', () {
    final StarSnapshotStore store = StarSnapshotStore(
      clock: () => DateTime(2026, 12, 8),
    );
    store.record(<Repo>[_repo('x/y', 42)]);
    final StarSnapshotStore restored = StarSnapshotStore()
      ..loadJson(store.toJson());
    expect(restored.history('x/y').single.stars, 42);
  });

  test('radar aggregates trending and fresh', () async {
    final GitHubRadar radar = GitHubRadar(
      client: GitHubClient(fetcher: _GitHubFetcher()),
    );
    final RadarResult result = await radar.load();
    expect(result.succeeded, isTrue);
    expect(result.trending, isNotEmpty);
    expect(result.fresh, isNotEmpty);
  });
}

Repo _repo(String name, int stars) => Repo(
      id: name,
      fullName: name,
      description: 'demo',
      url: 'https://github.com/$name',
      language: 'Go',
      topics: const <String>[],
      stars: stars,
      forks: stars ~/ 10,
      growthPercent: 0,
      followed: false,
      starHistory: const <double>[],
    );
