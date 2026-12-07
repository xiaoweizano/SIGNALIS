// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

enum AppSection {
  today('今日', 'Today', Icons.radar),
  discover('发现', 'Discover', Icons.explore_outlined),
  githubRadar('GitHub Radar', 'GitHub Radar', Icons.hub_outlined),
  briefing('每日简报', 'Briefing', Icons.article_outlined),
  library('资料库', 'Library', Icons.bookmarks_outlined),
  settings('设置', 'Settings', Icons.settings_outlined);

  const AppSection(this.label, this.labelEn, this.icon);

  final String label;
  final String labelEn;
  final IconData icon;

  String labelFor(String languageCode) =>
      languageCode == 'en' ? labelEn : label;
}
