import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_performance/firebase_performance.dart' show Trace;
import 'package:flutter/foundation.dart'
    show debugPrint, defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../core/analytics/analytics_service.dart';
import '../core/crashlytics/crashlytics_service.dart';
import '../core/notifications/fcm_notification_handler.dart';
import '../core/notifications/local_notification_service.dart';
import '../core/performance/performance_service.dart';
import 'firebase_options.dart';

/// Tidak ada auto-retry bawaan Riverpod: setiap provider data hanya fetch
/// saat diminta (build pertama / pull-to-refresh / tombol "Coba Lagi").
/// Mencegah request loop otomatis saat backend error/timeout — pengguna
/// selalu bisa retry manual, dan counter error tidak meledak di perangkat.
Duration? _noAutomaticRetry(int retryCount, Object error) => null;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final firebaseReady = await _initFirebaseIfSupported();
  Trace? appStartTrace;
  if (firebaseReady) {
    appStartTrace = await _setupFirebaseServices();
  }
  await _setupFcmNotificationHandlers(firebaseReady);

  runApp(const ProviderScope(retry: _noAutomaticRetry, child: SiakadApp()));

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    if (firebaseReady) AnalyticsService.appOpen();
    await _openInitialNotificationIfPresent(firebaseReady);
  });

  if (appStartTrace != null) {
    await PerformanceService.stopAppStart(appStartTrace);
  }
}

/// Inisialisasi Firebase Core — hanya Android & iOS.
///
/// Firebase hanya layanan pendukung: kegagalan inisialisasi dicatat via
/// [debugPrint] dan aplikasi tetap berjalan. Return value dipakai untuk
/// melewati layanan turunan agar tidak cascading error.
Future<bool> _initFirebaseIfSupported() async {
  if (kIsWeb) return false;
  final platform = defaultTargetPlatform;
  if (platform != TargetPlatform.android && platform != TargetPlatform.iOS) {
    return false;
  }
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    return true;
  } catch (e) {
    debugPrint('[FirebaseCore] Inisialisasi gagal: $e');
    return false;
  }
}

/// Setup layanan Firebase pendukung (Crashlytics, Performance).
Future<Trace?> _setupFirebaseServices() async {
  try {
    await CrashlyticsService.init();
  } catch (e) {
    debugPrint('[Crashlytics] init failed: $e');
  }
  try {
    final trace = PerformanceService.traceAppStart();
    await trace.start();
    return trace;
  } catch (e) {
    debugPrint('[Performance] start trace failed: $e');
    return null;
  }
}

Future<void> _setupFcmNotificationHandlers(bool firebaseReady) async {
  if (!firebaseReady || kIsWeb) return;
  final platform = defaultTargetPlatform;
  if (platform != TargetPlatform.android && platform != TargetPlatform.iOS) {
    return;
  }

  LocalNotificationService.onTap = FcmNotificationHandler.handleLocalTap;
  await LocalNotificationService.init();

  if (platform == TargetPlatform.android) {
    await LocalNotificationService.requestPermission();
  } else {
    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e) {
      debugPrint('[FCM] iOS permission request failed: $e');
    }
    // API ini untuk Apple; Android tidak memakainya (local notification dipakai).
    try {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );
    } catch (e) {
      debugPrint('[FCM] foreground presentation options failed: $e');
    }
  }

  FcmNotificationHandler.initialize();
  try {
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('[FCM] onBackgroundMessage failed: $e');
  }
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await _initFirebaseIfSupported();
  FcmNotificationHandler.processBackground(message);
}

/// Notifikasi yang membuka app dari terminated state.
Future<void> _openInitialNotificationIfPresent(bool firebaseReady) async {
  if (!firebaseReady || kIsWeb) return;
  final platform = defaultTargetPlatform;
  if (platform != TargetPlatform.android && platform != TargetPlatform.iOS) {
    return;
  }
  try {
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    FcmNotificationHandler.setInitialMessage(initial);
  } catch (e) {
    debugPrint('[FCM] getInitialMessage failed: $e');
  }
}
