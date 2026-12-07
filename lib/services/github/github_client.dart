import 'dart:convert';

import '../../models/repo.dart';
import '../net/fetch_client.dart';

/// GitHub REST client for trending/new-repo discovery and star snapshots.
/// Uses the public search API; a personal access token raises rate limits.
class GitHubClient {
  GitHubClient({HttpFetcher? fetcher, this.token = ''})
      : _fetcher = fetcher ?? FetchClient();

  final HttpFetcher _fetcher;
  final String token;

  Map<String, String> get _headers => <String, String>{
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  /// Repositories created in the last [days] days, most-starred first.
  Future<List<Repo>> trending({
    int days = 14,
    int limit = 20,
    String? language,
  }) async {
    final DateTime since = DateTime.now().subtract(Duration(days: days));
    final String date = since.toUtc().toIso8601String().substring(0, 10);
    final List<String> qualifiers = <String>[
      'created:>=$date',
      if (language != null && language.isNotEmpty)
        'language:${_escape(language)}',
    ];
    return _search('stars:>=50 ${qualifiers.join(' ')}', limit, sort: 'stars');
  }

  /// Recently created repositories with early traction.
  Future<List<Repo>> fresh({int limit = 20}) {
    return trending(days: 7, limit: limit);
  }

  Future<List<Repo>> followedRepos(List<String> fullNames) async {
    final List<Repo> result = <Repo>[];
    for (final String name in fullNames) {
      final Repo? repo = await repository(name);
      if (repo != null) {
        result.add(repo);
      }
    }
    return result;
  }

  Future<Repo?> repository(String fullName) async {
    final FetchResult response = await _fetcher.get(
      Uri.parse('https://api.github.com/repos/$fullName'),
      headers: _headers,
    );
    if (response.statusCode == 404) {
      return null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GitHubException('HTTP ${response.statusCode} for $fullName');
    }
    final Object? decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const GitHubException('unexpected repository payload');
    }
    return _toRepo(decoded);
  }

  Future<List<Repo>> _search(
    String query,
    int limit, {
    required String sort,
  }) async {
    final Uri uri = Uri.https(
      'api.github.com',
      '/search/repositories',
      <String, String>{
        'q': query,
        'sort': sort,
        'order': 'desc',
        'per_page': limit.toString(),
      },
    );
    final FetchResult response = await _fetcher.get(uri, headers: _headers);
    if (response.statusCode == 403 || response.statusCode == 429) {
      throw const GitHubException('API 限流：请在设置中配置 GitHub Token');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GitHubException('HTTP ${response.statusCode}');
    }
    final Object? decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
      throw const GitHubException('unexpected search payload');
    }
    return (decoded['items'] as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(_toRepo)
        .toList();
  }

  Repo _toRepo(Map<String, dynamic> json) {
    final String fullName = json['full_name'] as String? ?? '';
    final int stars = (json['stargazers_count'] as num?)?.toInt() ?? 0;
    final DateTime createdAt =
        DateTime.tryParse(json['created_at'] as String? ?? '') ??
            DateTime.now();
    final int ageDays =
        DateTime.now().difference(createdAt).inDays.clamp(1, 3650);
    // Velocity is only meaningful for young repos; snapshots provide real
    // growth percentages once multiple days are recorded.
    final double starsPerDay = ageDays <= 60 ? stars / ageDays : 0;
    final List<String> topics =
        (json['topics'] as List<dynamic>? ?? <dynamic>[])
            .whereType<String>()
            .toList();
    final String description = json['description'] as String? ?? '';
    final int forks = (json['forks_count'] as num?)?.toInt() ?? 0;
    return Repo(
      id: fullName,
      fullName: fullName,
      description: description.isEmpty ? '暂无描述' : description,
      url: json['html_url'] as String? ?? '',
      language: json['language'] as String? ?? 'Unknown',
      topics: topics.take(6).toList(),
      stars: stars,
      forks: forks,
      growthPercent: 0,
      starsPerDay: starsPerDay,
      followed: false,
      starHistory: const <double>[],
    );
  }

  String _escape(String value) => value.contains(' ') ? '"$value"' : value;
}

class GitHubException implements Exception {
  const GitHubException(this.message);

  final String message;

  @override
  String toString() => 'GitHubException: $message';
}
