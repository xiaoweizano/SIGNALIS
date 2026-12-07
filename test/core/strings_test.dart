import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/core/strings.dart';
import 'package:signalis/models/app_section.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/models/briefing.dart';
import 'package:signalis/models/feed_source.dart';

void main() {
  group('AppStrings', () {
    test('returns Chinese for zh and English for en', () {
      final AppStrings zh = AppStrings.of(AppLanguage.zh);
      final AppStrings en = AppStrings.of(AppLanguage.en);
      expect(zh.navToday, '今日');
      expect(en.navToday, 'Today');
      expect(zh.searchHint, contains('搜索'));
      expect(en.searchHint, contains('Search'));
    });

    test('brand terms are identical in both languages', () {
      final AppStrings zh = AppStrings.of(AppLanguage.zh);
      final AppStrings en = AppStrings.of(AppLanguage.en);
      expect(zh.activeSignals, en.activeSignals);
      expect(zh.navGithub, en.navGithub);
    });

    test('parameterised labels interpolate', () {
      final AppStrings zh = AppStrings.of(AppLanguage.zh);
      final AppStrings en = AppStrings.of(AppLanguage.en);
      expect(zh.signalsCount(3), '3 条信号');
      expect(en.signalsCount(3), '3 signals');
      expect(zh.readMinutes(5), '5 分钟阅读');
      expect(en.readMinutes(5), '5 min read');
    });

    test('every getter returns a non-empty string in both languages', () {
      final AppStrings en = AppStrings.of(AppLanguage.en);
      final AppStrings zh = AppStrings.of(AppLanguage.zh);
      for (final String value in <String>[
        en.todayTitle,
        en.discoverSubtitle,
        en.briefingSubtitle,
        en.librarySubtitle,
        en.settingsSubtitle,
        en.aboutBody,
        zh.todayTitle,
        zh.aboutBody,
      ]) {
        expect(value.trim(), isNotEmpty);
      }
    });
  });

  group('domain labels', () {
    test('categories switch language independently of the UI', () {
      expect(SignalCategory.ai.labelFor('zh'), 'AI 与模型');
      expect(SignalCategory.ai.labelFor('en'), 'AI & Models');
      expect(SignalCategory.security.labelFor('en'), 'Security');
    });

    test('sections switch language', () {
      expect(AppSection.library.labelFor('zh'), '资料库');
      expect(AppSection.library.labelFor('en'), 'Library');
    });

    test('source health and briefing status switch language', () {
      expect(SourceHealth.offline.labelFor('zh'), '离线');
      expect(SourceHealth.offline.labelFor('en'), 'Offline');
      expect(BriefingStatus.archived.labelFor('zh'), '已归档');
      expect(BriefingStatus.archived.labelFor('en'), 'Archived');
    });

    test('unknown language codes fall back to Chinese', () {
      expect(SignalCategory.ai.labelFor('fr'), 'AI 与模型');
      expect(AppSection.today.labelFor('de'), '今日');
    });
  });
}
