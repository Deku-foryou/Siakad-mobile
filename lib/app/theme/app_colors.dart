import 'package:flutter/material.dart';

/// Palet token warna SIAKAD Mobile — identitas emerald/mint premium.
///
/// Warna utama: deep emerald sebagai warna dominan + warna mint sebagai
/// aksen lembut. White surface (utama), shadow ringan.
/// Semua warna dibuat sebagai token di sini agar konsisten melalui tema.
class AppColors {
  const AppColors._();

  // ---- Primary (deep emerald premium) ----
  static const Color primary = Color(0xFF00474A); // Deep emerald (dominant)
  static const Color primaryDark = Color(0xFF002B2E);
  static const Color primaryLight = Color(0xFFD6F2E9); // Mint lembut
  static const Color primaryAccent = Color(
    0xFF019A7A,
  ); // Emerald bright (secondary)

  // ---- Background & Surface ----
  static const Color background = Color(0xFFF4FAF7); // pale green
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFFFFFFF);
  static const Color surfaceContainerHigh = Color(0xFFF0F5F2);
  static const Color surfaceContainerHighest = Color(0xFFEDF1EE);

  // ---- Text ----
  static const Color textMain = Color(
    0xFF111827,
  ); // dark charcoal (green-black)
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFFA8B5B0); // muted gray-green

  // ---- Border ----
  static const Color border = Color(0xFFD9E7E1); // mint border

  // ---- Semantic ----
  static const Color success = Color(0xFF05C976); // emerald green
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF0284C7);
}
