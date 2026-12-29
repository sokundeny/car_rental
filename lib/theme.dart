import 'package:flutter/material.dart';

/// Colours sampled from the Figma design.
abstract final class AppColors {
  static const navy = Color(0xFF151A2D);
  static const yellow = Color(0xFFFFCC03);
  static const amber = Color(0xFFFBBC05);
  static const nav = Color(0xFF0F1016);
  static const navIdle = Color(0xFF808288);
  static const grey = Color(0xFF6B6E78);
  static const border = Color(0xFFDDDDDD);
  static const surface = Color(0xFFF8F8F8);
  static const chip = Color(0xFFF3F3F3);
  static const badge = Color(0xFFDCFADB);
  static const badgeText = Color(0xFF1B6E2A);
  static const danger = Color(0xFFC62828);
}

final appTheme = ThemeData(
  fontFamily: 'Inter',
  // Same spacing in the browser as on a phone.
  visualDensity: VisualDensity.standard,
  scaffoldBackgroundColor: Colors.white,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.yellow,
    primary: AppColors.navy,
    onPrimary: Colors.white,
    secondary: AppColors.yellow,
    onSecondary: AppColors.navy,
    surface: Colors.white,
    onSurface: AppColors.navy,
    error: AppColors.danger,
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: Colors.white,
    showDragHandle: true,
  ),
  snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
);

TextStyle text(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.navy,
  String? family,
  double? height,
}) => TextStyle(
  fontSize: size,
  fontWeight: weight,
  color: color,
  fontFamily: family,
  height: height,
  letterSpacing: 0,
);

const medium = FontWeight.w500;
const semibold = FontWeight.w600;
