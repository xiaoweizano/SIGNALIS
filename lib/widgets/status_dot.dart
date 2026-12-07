// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import '../core/language_scope.dart';

import '../models/feed_source.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';

Color sourceHealthColor(SourceHealth health) {
  switch (health) {
    case SourceHealth.online:
      return AppColors.success;
    case SourceHealth.degraded:
      return AppColors.amber;
    case SourceHealth.offline:
      return AppColors.amber;
    case SourceHealth.disabled:
      return AppColors.mutedSteel;
  }
}

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.health, this.showLabel = false});

  final SourceHealth health;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final Color color = sourceHealthColor(health);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: <BoxShadow>[
              BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 6),
            ],
          ),
        ),
        if (showLabel) ...<Widget>[
          const SizedBox(width: 8),
          Text(health.labelFor(AppLanguageScope.languageOf(context).code),
              style: AppType.meta),
        ],
      ],
    );
  }
}
