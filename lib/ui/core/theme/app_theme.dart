import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Konfigurasi tema Material 3 utama untuk aplikasi Hakando.
abstract final class AppTheme {
  static SystemUiOverlayStyle get canvasOverlayStyle =>
      SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppColors.canvas,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.canvas,
        systemNavigationBarIconBrightness: Brightness.dark,
      );
  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.primaryCta,
      onPrimary: AppColors.onCta,
      primaryContainer: AppColors.secondaryTint,
      onPrimaryContainer: AppColors.primaryDark,
      secondary: AppColors.primary,
      onSecondary: AppColors.ink,
      secondaryContainer: AppColors.secondaryTint,
      onSecondaryContainer: AppColors.primaryDark,
      error: AppColors.danger,
      onError: AppColors.onCta,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.mutedText,
      outline: AppColors.warmBorder,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.canvas,
      textTheme: TextTheme(
        headlineLarge: AppTypography.h1,
        headlineMedium: AppTypography.h2,
        titleMedium: AppTypography.title,
        bodyLarge: AppTypography.bodyMd,
        bodyMedium: AppTypography.bodyMd,
        labelLarge: AppTypography.buttonPrimary,
        labelMedium: AppTypography.label,
        bodySmall: AppTypography.caption,
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }
}
