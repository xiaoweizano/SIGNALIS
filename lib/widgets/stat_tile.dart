// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'panel.dart';

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.hint,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return SignalisPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: AppColors.iceCyan),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label.toUpperCase(), style: AppType.label),
                const SizedBox(height: 4),
                Text(value, style: AppType.metric.copyWith(fontSize: 24)),
                if (hint != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(hint!, style: AppType.meta),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
