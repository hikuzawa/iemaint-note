import 'package:flutter/material.dart';

/// Nordic Home Care design tokens aligned with the approved Stitch design system
/// (`assets/3380749115761212399`).
class AppColors {
  AppColors._();

  // Primary (Sage Green / healthy / main actions)
  static const Color primary = Color(0xFF3A6B5C);
  static const Color primaryDark = Color(0xFF2B5347);
  static const Color primarySoft = Color(0xFFEDF4F1);
  static const Color primaryBorder = Color(0xFFC9DDD5);
  static const Color navActivePill = Color(0xFFC8EDE0);

  // Neutrals (Warm Linen journal surfaces)
  static const Color background = Color(0xFFF8F7F3);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF2F0EA);
  static const Color border = Color(0xFFE4E1D8);
  static const Color divider = Color(0xFFEFECE5);
  static const Color progressTrack = Color(0xFFEFECE5);
  static const Color grabber = Color(0xFFD4D0C7);

  // Typography
  static const Color textPrimary = Color(0xFF262928);
  static const Color textSecondary = Color(0xFF6D726E);
  static const Color textMuted = Color(0xFF8A8F8B);

  // Status tokens (always paired with icon + Japanese label)
  static const Color overdue = Color(0xFFD9534F);
  static const Color overdueSoft = Color(0xFFFCEEEE);
  static const Color dueSoon = Color(0xFFD97736);
  static const Color dueSoonSoft = Color(0xFFFDF3EA);
  static const Color healthy = Color(0xFF3A6B5C);
  static const Color healthySoft = Color(0xFFEDF4F1);

  // Annual cost breakdown chart palette
  static const Color chartConsumable = Color(0xFF3A6B5C);
  static const Color chartDisaster = Color(0xFFD97736);
  static const Color chartCleaning = Color(0xFF7FA396);
  static const Color chartRepair = Color(0xFFB8B3A6);
}

class AppTextStyles {
  AppTextStyles._();

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle metric(double size, {Color color = AppColors.textPrimary}) {
    return TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: color,
      fontFeatures: tabular,
      letterSpacing: -0.3,
    );
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData buildLight() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.dueSoon,
      tertiary: AppColors.textSecondary,
      error: AppColors.overdue,
      surface: AppColors.surface,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border, width: 1),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        labelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13.5,
        ),
        hintStyle: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 13.5,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
