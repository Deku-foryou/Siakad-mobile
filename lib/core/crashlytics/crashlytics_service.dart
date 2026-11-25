import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart'
    show debugPrint, FlutterError, FlutterErrorDetails;

/// Wrapper Firebase Crashlytics (Android & iOS).
///
/// Jangan kirim password, token, data pribadi siswa/pembayaran, atau log.
/// Catat error dengan pembatasan jumlah log — lihat dokumentasi FCM.
class CrashlyticsService {
  CrashlyticsService._();

  static bool _handlersInstalled = false;

  static Future<void> init() async {
    try {
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      installGlobalHandlers();
    } catch (e) {
      debugPrint('[Crashlytics] init failed: $e');
    }
  }

  static void installGlobalHandlers() {
    if (_handlersInstalled) return;
    FlutterError.onError = (details) {
      unawaited(recordFlutterError(details));
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(recordError(error: error, stackTrace: stack));
      return true;
    };
    _handlersInstalled = true;
  }

  static Future<void> recordFlutterError(FlutterErrorDetails details) async {
    try {
      await FirebaseCrashlytics.instance.recordFlutterError(details);
    } catch (e) {
      debugPrint('[Crashlytics] recordFlutterError failed: $e');
    }
  }

  static Future<void> recordError({
    required dynamic error,
    StackTrace? stackTrace,
    String? reason,
  }) async {
    try {
      await FirebaseCrashlytics.instance.recordError(
        error,
        stackTrace,
        reason: reason,
      );
    } catch (e) {
      debugPrint('[Crashlytics] recordError failed: $e');
    }
  }
}
