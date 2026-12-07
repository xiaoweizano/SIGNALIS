// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

enum AppSection {
  today('今日', Icons.radar),
  discover('发现', Icons.explore_outlined),
  githubRadar('GitHub Radar', Icons.hub_outlined),
  briefing('每日简报', Icons.article_outlined),
  library('资料库', Icons.bookmarks_outlined),
  settings('设置', Icons.settings_outlined);

  const AppSection(this.label, this.icon);

  final String label;
  final IconData icon;
}
