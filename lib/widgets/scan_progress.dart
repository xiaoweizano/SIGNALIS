// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class ScanProgressLine extends StatelessWidget {
  const ScanProgressLine({super.key, required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 2,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          value: progress.clamp(0, 1),
          backgroundColor: AppColors.signalBlue.withValues(alpha: 0.12),
          color: AppColors.iceCyan,
          minHeight: 2,
        ),
      ),
    );
  }
}
