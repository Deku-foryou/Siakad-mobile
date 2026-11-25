import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// Wrapper event Google Analytics for Firebase (Android & iOS).
///
/// Event didefinisikan di dokumentasi (LAPORAN Firebase Integrasi); fokus
/// server events utama: [appOpen], [loginSuccess], [logout],
/// [notificationOpen], [pageView].
///
/// Jangan kirim identitas siswa (NIS/NISN/email/nomor HP), data pribadi, atau
/// data pembayaran — lihat dokumentasi FCM/Analytics.
class AnalyticsService {
  AnalyticsService._();

  static FirebaseAnalytics get _instance => FirebaseAnalytics.instance;

  static const String eventAppOpen = 'app_open';
  static const String eventLoginSuccess = 'login_success';
  static const String eventLogout = 'logout';
  static const String eventNotificationOpen = 'app_notification_open';
  static const String eventPageView = 'page_view';
  static const String eventNotificationReceived = 'notification_received';

  /// Catat app open (logon dilakukan sekali per install, bukan setiap open).
  static Future<void> appOpen() => _track(eventAppOpen);

  /// Catat event login (tanpa password/username — hanya role).
  static Future<void> loginSuccess({String? role}) =>
      _track(eventLoginSuccess, {'role': role ?? ''});

  static Future<void> logout() => _track(eventLogout);

  /// Catat pembukaan notifikasi (dengan notification_id, bukan isi pesan).
  static Future<void> notificationOpen({String? notificationId}) => _track(
    eventNotificationOpen,
    _params({'notification_id': notificationId}),
  );

  static Future<void> notificationReceived({String? notificationId}) => _track(
    eventNotificationReceived,
    _params({'notification_id': notificationId}),
  );

  static Future<void> pageView({String? screenName}) =>
      _track(eventPageView, _params({'screen_name': screenName}));

  static Map<String, Object> _params(Map<String, Object?> params) =>
      Map.fromEntries(
        params.entries
            .where((e) => e.value != null)
            .map((e) => MapEntry(e.key, e.value as Object)),
      );

  static Future<void> _track(String name, [Map<String, Object>? params]) async {
    try {
      final analytics = _instance;
      if (params == null) {
        await analytics.logEvent(name: name);
      } else {
        await analytics.logEvent(name: name, parameters: params);
      }
    } catch (e) {
      debugPrint('[Analytics] $name failed: $e');
    }
  }
}
