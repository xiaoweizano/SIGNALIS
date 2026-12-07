// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class BrandBackground extends StatelessWidget {
  const BrandBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[AppColors.voidBlue, AppColors.deepSpace],
        ),
      ),
      child: SizedBox.expand(child: child),
    );
  }
}
