/// Konstanta aplikasi lintas fitur.
library;

class AppConstants {
  const AppConstants._();

  static const String appName = 'SIAKAD Mobile';
  static const String appTagline = 'Sistem Informasi Akademik';

  /// Versi aplikasi (dari pubspec.yaml) — dikirim ke backend FCM Token.
  static const String appVersion = '1.0.0+1';

  /// Role mobile yang diizinkan masuk aplikasi. Role lain (admin/superadmin/
  /// walikelas/dsb.) tetap di website Laravel — ditegakkan backend (403)
  /// dan sebagai defense-in-depth juga di client.
  static const List<String> mobileRoles = ['siswa', 'guru', 'wali'];

  static bool isMobileRole(String? role) =>
      role != null && mobileRoles.contains(role);
}
