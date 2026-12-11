import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF243C67);
  static const secondary = Color(0xFF4169A1);
  static const background = Color(0xFFF5F7FB);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF202B3C);

  /// Brand secondary text. Use only for large or decorative text.
  static const textSecondary = Color(0xFF788397);

  /// Darker grey that stays readable at small sizes.
  static const textMuted = Color(0xFF5F6A7E);
  static const success = Color(0xFF16A36A);
  static const warning = Color(0xFFF0A43A);
  static const danger = Color(0xFFE05252);
  static const border = Color(0xFFE3E8F1);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary).copyWith(
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    error: AppColors.danger,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    // Add the Inter font files under assets and declare them in pubspec.yaml
    // to use Inter. Until then Flutter falls back to Roboto.
    fontFamily: 'Inter',
    fontFamilyFallback: const ['Roboto'],
    dividerColor: AppColors.border,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: shape, minimumSize: const Size(0, 40)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        minimumSize: const Size(0, 40),
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Color(0xFFD5DCE9)),
      ),
    ),
  );
}
