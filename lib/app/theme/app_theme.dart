import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Theme Material 3 — Light default, palet SIAKAD (teal akademik).
///
/// Kebijakan warna: background utama putih (#FAFBFC), card & form
/// putih bersih, teal hanya untuk aksen (primary/button), border
/// tipis #E5E7EB, radius konsisten 12. Dark tetap tersedia
/// (fallback OS), tapi default = Light.
class AppTheme {
  const AppTheme._();

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: brightness,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: Colors.white,
          primaryContainer: AppColors.primaryLight,
          onPrimaryContainer: AppColors.primaryDark,
          secondary: AppColors.primary,
          secondaryContainer: AppColors.primaryLight,
          onSecondaryContainer: AppColors.primaryDark,
          tertiary: AppColors.primary,
          onTertiary: Colors.white,
          surface: AppColors.surface,
          onSurface: AppColors.textMain,
          onSurfaceVariant: AppColors.textSecondary,
          surfaceContainer: AppColors.surface,
          surfaceContainerLow: AppColors.surface,
          surfaceContainerLowest: AppColors.background,
          surfaceContainerHigh: AppColors.surfaceContainerHigh,
          surfaceContainerHighest: AppColors.surfaceContainerHighest,
          surfaceTint: AppColors.primary,
          outline: AppColors.border,
          outlineVariant: AppColors.surfaceContainerHighest,
          error: AppColors.error,
          onError: Colors.white,
          errorContainer: const Color(0xFFFEE2E2),
          onErrorContainer: AppColors.error,
          inverseSurface: AppColors.textMain,
          onInverseSurface: AppColors.surface,
        );

    final textTheme = _textTheme(scheme);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textMain,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: AppColors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
          foregroundColor: AppColors.primary,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          borderSide: BorderSide(color: AppColors.border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          borderSide: BorderSide(color: AppColors.border, width: 1),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          borderSide: BorderSide(color: AppColors.error, width: 1),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        labelStyle: textTheme.titleSmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          side: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHighest,
        labelStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
  }

  static TextTheme _textTheme(ColorScheme scheme) {
    return TextTheme(
      headlineSmall: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
      headlineMedium: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 18,
      ),
      titleLarge: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
      titleMedium: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      titleSmall: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      bodyLarge: const TextStyle(fontSize: 16, height: 1.4),
      bodyMedium: const TextStyle(fontSize: 14, height: 1.4),
      bodySmall: const TextStyle(fontSize: 13, height: 1.4),
      labelLarge: const TextStyle(fontSize: 14),
      labelMedium: const TextStyle(fontSize: 13),
      labelSmall: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
    ).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
  }
}
