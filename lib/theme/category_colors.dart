// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/article.dart';
import '../theme/tokens.dart';

Color categoryColor(SignalCategory category) {
  switch (category) {
    case SignalCategory.ai:
      return AppColors.signalBlue;
    case SignalCategory.quantum:
      return AppColors.electricViolet;
    case SignalCategory.robotics:
      return AppColors.iceCyan;
    case SignalCategory.space:
      return AppColors.electricViolet;
    case SignalCategory.biotech:
      return AppColors.success;
    case SignalCategory.energy:
      return AppColors.amber;
    case SignalCategory.chips:
      return AppColors.iceCyan;
    case SignalCategory.security:
      return AppColors.amber;
    case SignalCategory.climate:
      return AppColors.success;
    case SignalCategory.other:
      return AppColors.mutedSteel;
  }
}
