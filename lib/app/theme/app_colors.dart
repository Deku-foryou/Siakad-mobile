import 'package:flutter/material.dart';

/// SIAKAD Mobile — design tokens warna.
///
/// Arah visual: **Minimal Neutral + AI Purple** (mengikuti ui-ux-pro-max).
/// Permukaan & teks memakai netral (abu/putih/hitam lembut), aksen tunggal
/// **AI Purple** (`aiPurple`, violet-600) untuk aksi/CTA/focus, plus warna
/// semantik (success/warning/error/info) yang terpisah. Seluruh layar mengambil
/// warna dari token ini melalui `Theme.of(context).colorScheme`; tidak ada
/// warna hardcode per-halaman.
///
/// Nama token lama dipertahankan (mis. `warmIvory`, `inkNavy`, `sageTeal`,
/// `terracotta`, `mutedGold`) agar tidak memutus kode pemanggil, namun nilainya
/// diarahkan ulang ke palet netral + purple. Token warisan yang tidak lagi
/// dipakai scheme tetap disediakan sebagai kompatibilitas.
class AppColors {
  const AppColors._();

  // ---- AI Purple accent (aksen tunggal) ----
  /// AI purple utama (violet-600).
  static const Color aiPurple = Color(0xFF7C3AED);

  /// AI purple lebih gelap (violet-700) untuk teks/aksi di atas permukaan terang.
  static const Color aiPurpleDark = Color(0xFF6D28D9);

  /// AI purple lebih terang (violet-500).
  static const Color aiPurpleMedium = Color(0xFF8B5CF6);

  /// AI purple lembut (violet-100) untuk container/seleksi.
  static const Color aiPurpleLight = Color(0xFFEDE9FE);

  /// AI purple pucat (violet-50) untuk latar container.
  static const Color aiPurpleSurface = Color(0xFFF5F3FF);

  /// Alias kompatibilitas: aksen purple terbatas.
  static const Color purpleAccent = aiPurple;

  // ---- Baseline neutral palette ----
  /// Latar netral terang.
  static const Color warmIvory = Color(0xFFFAFAFA);

  /// Teks netral near-black.
  static const Color inkNavy = Color(0xFF171717);

  /// Permukaan putih.
  static const Color warmWhite = Color(0xFFFFFFFF);

  // Token warisan (kompatibilitas; tidak lagi dipakai sebagai aksen scheme).
  /// Sage Teal warisan.
  static const Color sageTeal = Color(0xFF648B80);

  /// Terracotta warisan.
  static const Color terracotta = Color(0xFFD47C60);

  /// Muted Gold warisan.
  static const Color mutedGold = Color(0xFFD6B66F);

  // ---- Primary (AI purple accent) ----
  static const Color primary = aiPurple;
  static const Color primaryDark = aiPurpleDark;
  static const Color primaryLight = aiPurpleLight;
  static const Color primaryAccent = aiPurple;
  static const Color onPrimary = warmWhite;

  // ---- Secondary / accent (netral + purple) ----
  /// Sekunder netral (abu-abu), tidak bersaing dengan aksen purple.
  static const Color secondary = Color(0xFF52525B);
  static const Color onSecondary = warmWhite;
  static const Color accent = aiPurple;
  static const Color onAccent = warmWhite;
  static const Color highlight = aiPurpleLight;
  static const Color onHighlight = aiPurpleDark;

  // ---- Background & surface (neutral) ----
  static const Color background = warmIvory;
  static const Color surface = warmWhite;
  static const Color surfaceSecondary = Color(0xFFF4F4F5);
  static const Color surfaceVariant = Color(0xFFF4F4F5);
  static const Color surfaceContainerLow = Color(0xFFFAFAFA);
  static const Color surfaceContainerHigh = Color(0xFFE4E4E7);
  static const Color surfaceContainerHighest = Color(0xFFD4D4D8);

  // ---- Text ----
  static const Color textMain = inkNavy;
  static const Color textPrimary = inkNavy;
  static const Color textSecondary = Color(0xFF52525B);
  static const Color textMuted = Color(0xFF71717A);
  static const Color onSurfaceVariant = Color(0xFF52525B);

  // ---- Border / divider ----
  static const Color border = Color(0xFFD4D4D8);
  static const Color divider = Color(0xFFE4E4E7);
  static const Color disabled = Color(0xFFD4D4D8);

  // ---- Semantic (terpisah dari aksen purple) ----
  static const Color success = Color(0xFF3F7D5C);
  static const Color warning = Color(0xFFB57A1F);
  static const Color error = Color(0xFFB4453A);
  static const Color info = Color(0xFF4F6F8C);

  /// Tint lembut untuk chip status / banner.
  static const Color successSurface = Color(0xFFEAF3ED);
  static const Color warningSurface = Color(0xFFF8F0E1);
  static const Color errorSurface = Color(0xFFF7EAE8);
  static const Color infoSurface = Color(0xFFEAEFF5);

  // ---- Dark mode surfaces (neutral dark fallback) ----
  static const Color darkBackground = Color(0xFF111111);
  static const Color darkSurface = Color(0xFF171717);
  static const Color darkSurfaceHigh = Color(0xFF262626);
  static const Color darkSurfaceHighest = Color(0xFF404040);
  static const Color darkTextPrimary = Color(0xFFFAFAFA);
  static const Color darkTextSecondary = Color(0xFFA1A1AA);
  static const Color darkBorder = Color(0xFF404040);
  static const Color darkDivider = Color(0xFF262626);
}

/// Kontras teks (WCAG-style) — util ringan untuk warna di atas warna.
Color contrastOn(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
    ? Colors.white
    : AppColors.inkNavy;
