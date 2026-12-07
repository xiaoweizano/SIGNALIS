// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../features/article/article_page.dart';
import '../state/app_store.dart';
import '../state/scope.dart';

void openArticle(BuildContext context, String articleId) {
  final AppStore store = SignalisScope.read(context);
  store.markRead(articleId);
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (BuildContext context) => ArticlePage(articleId: articleId),
    ),
  );
}
