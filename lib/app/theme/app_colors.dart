import 'package:flutter/material.dart';

/// Palet token warna SIAKAD Mobile — Light default, teal sebagai aksen.
///
/// Semua warna dibuat sebagai token di sini agar konsisten melalui tema.
class AppColors {
  const AppColors._();

  // ---- Primary (akcent teal akademik) ----
  static const Color primary = Color(0xFF008F7A);
  static const Color primaryDark = Color(0xFF007566);
  static const Color primaryLight = Color(0xFFE6F5F2);

  // ---- Background & Surface ----
  static const Color background = Color(0xFFFAFBFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFFFFFFF);
  static const Color surfaceContainerHigh = Color(0xFFF9FAFB);
  static const Color surfaceContainerHighest = Color(0xFFF1F5F9);

  // ---- Text ----
  static const Color textMain = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);

  // ---- Border ----
  static const Color border = Color(0xFFE5E7EB);

  // ---- Semantic ----
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF0284C7);
}
