// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import 'tokens.dart';

ThemeData buildSignalisTheme() {
  const ColorScheme scheme = ColorScheme.dark(
    primary: AppColors.signalBlue,
    onPrimary: AppColors.voidBlue,
    secondary: AppColors.electricViolet,
    onSecondary: AppColors.voidBlue,
    surface: AppColors.deepSpace,
    onSurface: AppColors.silver,
    error: AppColors.amber,
    onError: AppColors.voidBlue,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.voidBlue,
    dividerColor: AppColors.panelBorder,
    fontFamily: 'Segoe UI',
    fontFamilyFallback: const <String>[
      'Microsoft YaHei',
      'PingFang SC',
      'Noto Sans CJK SC',
      'sans-serif',
    ],
    splashColor: AppColors.signalBlue.withValues(alpha: 0.08),
    highlightColor: AppColors.signalBlue.withValues(alpha: 0.04),
  );
}
