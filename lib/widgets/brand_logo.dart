// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../theme/typography.dart';

/// Displays the approved original logo asset. The artwork is never redrawn,
/// recolored, cropped or overlaid.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 40,
    this.showWordmark = false,
    this.wordmarkSize = 11,
  });

  final double size;
  final bool showWordmark;
  final double wordmarkSize;

  @override
  Widget build(BuildContext context) {
    final Widget logo = ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: Image.asset(
        'assets/brand/icons/linux/signalis-icon-512.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        semanticLabel: 'SIGNALIS logo',
      ),
    );
    if (!showWordmark) {
      return logo;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        logo,
        const SizedBox(width: 12),
        Text(
          'SIGNALIS',
          style: AppType.label.copyWith(
            color: AppColors.silver,
            fontSize: wordmarkSize,
            letterSpacing: wordmarkSize * 0.24,
          ),
        ),
      ],
    );
  }
}
