import 'package:flutter/material.dart';

/// SIAKAD Mobile — design tokens warna.
///
/// Arah visual: **Modern Editorial EdTech — Warm, Refined, Contemporary**.
/// Warm Ivory background, Ink Navy text, warm white surfaces, Sage Teal
/// primary, Terracotta accent, Muted Gold highlight. Seluruh layar mengambil
/// warna dari token ini melalui `Theme.of(context).colorScheme`; tidak ada
/// warna hardcode per-halaman.
class AppColors {
  const AppColors._();

  // ---- Baseline editorial palette ----
  /// Warm Ivory background.
  static const Color warmIvory = Color(0xFFF5F2EA);

  /// Ink Navy primary text.
  static const Color inkNavy = Color(0xFF252B38);

  /// Sage Teal secondary accent (not dominant purple).
  static const Color sageTeal = Color(0xFF648B80);

  /// Terracotta accent.
  static const Color terracotta = Color(0xFFD47C60);

  /// Muted Gold highlight.
  static const Color mutedGold = Color(0xFFD6B66F);

  /// Warm White surface.
  static const Color warmWhite = Color(0xFFFFFEFB);

  // ---- Primary ----
  static const Color primary = sageTeal;
  static const Color primaryDark = Color(0xFF3F665B);
  static const Color primaryLight = Color(0xFFE5EFEB);
  static const Color primaryAccent = terracotta;
  static const Color onPrimary = warmWhite;

  // ---- Secondary / accent ----
  static const Color secondary = sageTeal;
  static const Color onSecondary = warmWhite;
  static const Color accent = terracotta;
  static const Color onAccent = warmWhite;
  static const Color highlight = mutedGold;
  static const Color onHighlight = inkNavy;

  /// Limited secondary purple accent only where required; not dominant.
  static const Color purpleAccent = Color(0xFF7A6BA8);

  // ---- Background & surface ----
  static const Color background = warmIvory;
  static const Color surface = warmWhite;
  static const Color surfaceSecondary = Color(0xFFF8F6F1);
  static const Color surfaceVariant = Color(0xFFF1EDE4);
  static const Color surfaceContainerLow = warmWhite;
  static const Color surfaceContainerHigh = Color(0xFFF3EFE7);
  static const Color surfaceContainerHighest = Color(0xFFEDE8DE);

  // ---- Text ----
  static const Color textMain = inkNavy;
  static const Color textPrimary = inkNavy;
  static const Color textSecondary = Color(0xFF5C6470);
  static const Color textMuted = Color(0xFF7A808C);
  static const Color onSurfaceVariant = Color(0xFF5F6772);

  // ---- Border / divider ----
  static const Color border = Color(0xFFDCD6C9);
  static const Color divider = Color(0xFFE9E3D8);
  static const Color disabled = Color(0xFFCFC9BD);

  // ---- Semantic ----
  static const Color success = Color(0xFF3F7D5C);
  static const Color warning = Color(0xFFB57A1F);
  static const Color error = Color(0xFFB4453A);
  static const Color info = Color(0xFF4F6F8C);

  /// Tint lembut untuk chip status / banner.
  static const Color successSurface = Color(0xFFEAF3ED);
  static const Color warningSurface = Color(0xFFF8F0E1);
  static const Color errorSurface = Color(0xFFF7EAE8);
  static const Color infoSurface = Color(0xFFEAEFF5);

  // ---- Dark mode surfaces (warm dark fallback) ----
  static const Color darkBackground = Color(0xFF141719);
  static const Color darkSurface = Color(0xFF1B1F21);
  static const Color darkSurfaceHigh = Color(0xFF23282A);
  static const Color darkSurfaceHighest = Color(0xFF2C3234);
  static const Color darkTextPrimary = Color(0xFFF1EEE7);
  static const Color darkTextSecondary = Color(0xFFC2C0B9);
  static const Color darkBorder = Color(0xFF3A403E);
  static const Color darkDivider = Color(0xFF303634);
}

/// Kontras teks (WCAG-style) — util ringan untuk warna di atas warna.
Color contrastOn(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
    ? Colors.white
    : AppColors.inkNavy;
