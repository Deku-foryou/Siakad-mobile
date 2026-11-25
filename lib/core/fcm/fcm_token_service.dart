// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show debugPrint, defaultTargetPlatform, kIsWeb, TargetPlatform;

import '../../core/constants/app_constants.dart';
import 'fcm_device_token_repository.dart';

/// Layanan pendaftaran token perangkat FCM ke Laravel backend.
///
/// Fitur:
/// - Minta token FCM (Android & iOS) via FirebaseMessaging.instance.getToken().
/// - Daftarkan token ke backend setelah login/restore (FcmDeviceTokenRepository).
/// - Langganan auto-refresh token ke Laravel.
class FcmTokenService {
  FcmTokenService._();

  /// Daftarkan token FCM ke backend. Return true bila token dapat diperoleh
  /// dan didaftarkan; false bila tidak didukung/ditolak — app tetap berjalan.
  static Future<bool> register({
    required FcmDeviceTokenRepository repo,
    String? appVersion,
    void Function(String token)? onToken,
  }) async {
    if (!_isSupported()) return false;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) {
        return false;
      }
      await repo.register(
        token: token,
        platform: _platformName(),
        appVersion: appVersion ?? AppConstants.appVersion,
      );
      if (onToken != null) onToken(token);
      return true;
    } catch (e) {
      debugPrint('[FCM] register failed: $e');
      return false;
    }
  }

  /// Unregister token FCM dari backend (logout/session expiry).
  static Future<void> unregister({
    required FcmDeviceTokenRepository repo,
    String? token,
  }) async {
    if (!_isSupported()) return;
    try {
      final tokenValue = token ?? await FirebaseMessaging.instance.getToken();
      if (tokenValue != null && tokenValue.isNotEmpty) {
        await repo.unregister(token: tokenValue);
      }
    } catch (e) {
      debugPrint('[FCM] unregister failed: $e');
    }
  }

  /// Langganan refresh token — mendaftarkan ke Laravel otomatis.
  static Future<StreamSubscription<String>?> onTokenRefresh({
    required FcmDeviceTokenRepository repo,
    String? appVersion,
    void Function(String token)? onToken,
  }) async {
    if (!_isSupported()) return null;
    try {
      String? previousToken = await FirebaseMessaging.instance.getToken();
      return FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
        if (token.isEmpty || token == previousToken) return;
        final oldToken = previousToken;
        if (oldToken != null && oldToken.isNotEmpty) {
          try {
            await repo.unregister(token: oldToken);
          } catch (e) {
            debugPrint('[FCM] refresh unregister failed: $e');
          }
        }
        try {
          await repo.register(
            token: token,
            platform: _platformName(),
            appVersion: appVersion ?? AppConstants.appVersion,
          );
          previousToken = token;
          if (onToken != null) onToken(token);
        } catch (e) {
          debugPrint('[FCM] refresh register failed: $e');
        }
      });
    } catch (e) {
      debugPrint('[FCM] onTokenRefresh failed: $e');
      return null;
    }
  }

  static bool _isSupported() {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  static String _platformName() {
    if (defaultTargetPlatform == TargetPlatform.android) return 'android';
    if (defaultTargetPlatform == TargetPlatform.iOS) return 'ios';
    if (defaultTargetPlatform == TargetPlatform.macOS) return 'macos';
    if (defaultTargetPlatform == TargetPlatform.windows) return 'windows';
    if (defaultTargetPlatform == TargetPlatform.linux) return 'linux';
    return 'unknown';
  }
}
