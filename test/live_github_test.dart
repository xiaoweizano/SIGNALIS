// Live GitHub Radar test. Skipped unless SIGNALIS_LIVE_TEST=1.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/models/repo.dart';
import 'package:signalis/services/github/github_client.dart';

void main() {
  test(
    'fetches trending repositories from the GitHub API',
    () async {
      final GitHubClient client = GitHubClient();
      final List<Repo> repos = await client.trending(limit: 8);
      // ignore: avoid_print
      print('trending=${repos.length}');
      for (final Repo repo in repos.take(5)) {
        // ignore: avoid_print
        print('  ${repo.fullName} ★${repo.stars} '
            '${repo.language} +${repo.growthPercent.toStringAsFixed(1)}%');
      }
      expect(repos, isNotEmpty);
      expect(repos.first.fullName, contains('/'));
      expect(repos.first.stars, greaterThan(0));
    },
    timeout: const Timeout(Duration(minutes: 2)),
    skip: Platform.environment['SIGNALIS_LIVE_TEST'] != '1'
        ? 'set SIGNALIS_LIVE_TEST=1 to run live network tests'
        : false,
  );
}
