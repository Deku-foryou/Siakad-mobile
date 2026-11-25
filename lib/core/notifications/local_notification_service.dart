import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show debugPrint, defaultTargetPlatform, TargetPlatform;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'fcm_notification_handler.dart';

/// Penampil notifikasi sistem untuk pesan FCM foreground Android.
///
/// FCM native tidak menampilkan notifikasi sistem saat aplikasi aktif;
/// `setForegroundNotificationPresentationOptions` hanya berlaku di Apple.
/// Background/terminated tetap dibiarkan ke FCM native agar tidak dobel.
class LocalNotificationService {
  LocalNotificationService._();

  static const String channelId = 'siakad_notifikasi';
  static const String channelName = 'Notifikasi SIAKAD';
  static const String channelDescription =
      'Notifikasi pengingat dan informasi SIAKAD.';

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static void Function(String payload)? onTap;

  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  static Future<void> init() async {
    if (_initialized || !_isAndroid) return;
    try {
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) onTap?.call(payload);
        },
      );
      _initialized = true;
    } catch (e) {
      debugPrint('[LocalNotification] init failed: $e');
    }
  }

  /// Request POST_NOTIFICATIONS (Android 13+) — gagal/denied ditelan aman.
  static Future<bool> requestPermission() async {
    if (!_isAndroid) return true;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission() ?? false;
      return granted;
    } catch (e) {
      debugPrint('[LocalNotification] permission failed: $e');
      return false;
    }
  }

  static Future<void> showForeground(RemoteMessage message) async {
    if (!_isAndroid || !_initialized) return;
    final payload = FcmNotificationHandler.parse(message);
    final id = FcmNotificationHandler.notificationIdOf(payload);
    final androidId = id == null
        ? DateTime.now().millisecondsSinceEpoch.remainder(2147483647)
        : (int.tryParse(id) ?? id.hashCode).remainder(2147483647).abs();

    try {
      await _plugin.show(
        androidId,
        message.notification?.title ?? 'Notifikasi SIAKAD',
        message.notification?.body ?? 'Ada notifikasi baru di SIAKAD.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.message,
            visibility: NotificationVisibility.private,
          ),
        ),
        payload: jsonEncode(payload),
      );
    } catch (e) {
      debugPrint('[LocalNotification] show failed: $e');
    }
  }
}
