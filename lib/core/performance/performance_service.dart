import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// Wrapper Firebase Performance Monitoring (Android & iOS).
///
/// Fitur yang diringkas (spesifikasi FCM):
/// - App startup trace.
/// - HTTP request monitoring pasif.
/// - Custom trace untuk operasi krusial (lihat dokumentasi).
class PerformanceService {
  PerformanceService._();

  static Trace traceAppStart() =>
      FirebasePerformance.instance.newTrace('app_start');

  static Future<void> stopAppStart(Trace trace) async {
    try {
      await trace.stop();
    } catch (e) {
      debugPrint('[Performance] stop trace failed: $e');
    }
  }
}
