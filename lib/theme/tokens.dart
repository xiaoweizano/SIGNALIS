// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

/// SIGNALIS brand tokens. The logo itself must never be reconstructed from
/// these colors; they are for interface surfaces only.
class AppColors {
  AppColors._();

  static const Color voidBlue = Color(0xFF050A14);
  static const Color deepSpace = Color(0xFF0A1222);
  static const Color signalBlue = Color(0xFF087EFF);
  static const Color iceCyan = Color(0xFF36D5FF);
  static const Color electricViolet = Color(0xFF7957FF);
  static const Color silver = Color(0xFFDCE8F5);
  static const Color mutedSteel = Color(0xFF8295AA);
  static const Color amber = Color(0xFFFFB45C);
  static const Color panelBorder = Color(0x1FDCE8F5);
  static const Color success = Color(0xFF4ADE9A);
}

class AppSpacing {
  AppSpacing._();

  static const double page = 28;
  static const double card = 20;
  static const double gutter = 16;
  static const double section = 28;
  static const double maxContentWidth = 1440;
}

class AppRadii {
  AppRadii._();

  static const double panel = 18;
  static const double card = 14;
  static const double chip = 999;
}
