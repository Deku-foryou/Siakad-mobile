/// Skala spacing, radius, ukuran komponen, dan breakpoint responsif.
///
/// Ritme 4/8 dipakai konsisten di seluruh aplikasi. Default radius dibuat
/// lebih lembut (16) untuk kesan premium SaaS, dengan varian kecil/besar.
class AppSpacing {
  const AppSpacing._();

  // ---- spacing rhythm 4/8 ----
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double xxxl = 64;

  /// Radii komponen. `radius` adalah default (card, tombol, input).
  static const double radiusSm = 10;
  static const double radius = 16;
  static const double radiusMd = 14;
  static const double radiusLg = 20;
  static const double radiusXl = 24;
  static const double radiusPill = 999;

  /// Konten horizontal gutter.
  static const double gutter = 20;
  static const double gutterSm = 12;
  static const double gutterLg = 24;

  /// Minimum touch target (Android 48dp / iOS 44pt).
  static const double minTouch = 48;

  /// Ukuran ikon token (konsisten).
  static const double iconSm = 18;
  static const double iconMd = 22;
  static const double iconLg = 28;
  static const double iconXl = 34;

  /// Tinggi komponen.
  static const double inputHeight = 54;
  static const double buttonHeight = 52;
  static const double appBarHeight = 60;
  static const double navBarHeight = 72;
  static const double cardElevation = 0;

  /// Batas lebar konten agar nyaman dibaca di tablet/desktop/web.
  static const double contentMaxWidth = 760;
  static const double formMaxWidth = 440;

  /// Breakpoint sederhana (logical px).
  static const double compactWidth = 360;
  static const double tabletWidth = 720;
  static const double desktopWidth = 1024;
}
