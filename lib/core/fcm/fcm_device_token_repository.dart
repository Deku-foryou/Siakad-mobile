import 'package:dio/dio.dart';

/// Repositori token perangkat FCM (malas, Sanctum).
/// - POST /devices/fcm-token — daemonftarkan/perbarui token.
/// - DELETE /devices/fcm-token — cabut token.
class FcmDeviceTokenRepository {
  FcmDeviceTokenRepository(this._dio);

  final Dio _dio;

  /// Daftarkan/perbarui token perangkat milik user yang terautentikasi.
  /// [token] — token FCM yang diperlukan (wajib).
  /// [platform] — 'android' | 'ios'.
  /// [appVersion] — versi aplikasi saat pendaftaran (opsional).
  Future<void> register({
    required String token,
    required String platform,
    String? appVersion,
  }) async {
    final data = <String, Object?>{'fcm_token': token, 'platform': platform};
    if (appVersion != null) data['app_version'] = appVersion;
    await _dio.post<dynamic>('/devices/fcm-token', data: data);
  }

  /// Cabut token FCM milik user yang terautentikasi.
  Future<void> unregister({required String token}) async {
    await _dio.delete<dynamic>(
      '/devices/fcm-token',
      data: {'fcm_token': token},
    );
  }
}
