// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/article.dart';
import '../theme/category_colors.dart';
import '../theme/typography.dart';

class SignalCategoryBadge extends StatelessWidget {
  const SignalCategoryBadge({super.key, required this.category});

  final SignalCategory category;

  @override
  Widget build(BuildContext context) {
    final Color color = categoryColor(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        category.label,
        style: AppType.label.copyWith(color: color, letterSpacing: 0.6),
      ),
    );
  }
}
