// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import 'tokens.dart';

/// Editorial / technical type scale. No third-party font package is used;
/// Flutter falls back to the platform sans-serif stack.
class AppType {
  AppType._();

  static const TextStyle wordmark = TextStyle(
    fontSize: 42,
    fontWeight: FontWeight.w600,
    letterSpacing: 10,
    color: AppColors.silver,
  );

  static const TextStyle tagline = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 3.2,
    color: AppColors.iceCyan,
  );

  static const TextStyle display = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w600,
    height: 1.18,
    letterSpacing: 0.4,
    color: AppColors.silver,
  );

  static const TextStyle pageTitle = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w600,
    height: 1.25,
    color: AppColors.silver,
  );

  static const TextStyle section = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: AppColors.silver,
  );

  static const TextStyle cardTitle = TextStyle(
    fontSize: 16.5,
    fontWeight: FontWeight.w600,
    height: 1.45,
    color: AppColors.silver,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    height: 1.7,
    color: AppColors.silver,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontSize: 14,
    height: 1.7,
    color: AppColors.mutedSteel,
  );

  static const TextStyle meta = TextStyle(
    fontSize: 12,
    height: 1.4,
    color: AppColors.mutedSteel,
  );

  static const TextStyle label = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.2,
    color: AppColors.mutedSteel,
  );

  static const TextStyle metric = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    height: 1.1,
    color: AppColors.silver,
  );
}
