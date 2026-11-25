import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../analytics/analytics_service.dart';
import 'local_notification_service.dart';

/// Penanganan payload notifikasi dari FCM (foreground, background, terminated).
///
/// Payload internal hanya berisi [payloadKeyNotificationId] dan
/// [payloadKeyNotificationType]. Detail (judul/isi) selalu diambil ulang dari
/// backend melalui API setelah otorisasi pengguna.
class FcmNotificationHandler {
  FcmNotificationHandler._();

  static const String payloadKeyNotificationId = 'notification_id';
  static const String payloadKeyNotificationType = 'notification_type';

  /// legacy keys tidak lagi diteruskan ke callback/internal payload.
  static const String payloadKeyTitle = 'title';
  static const String payloadKeyBody = 'body';

  static const Set<String> allowedDataKeys = {
    payloadKeyNotificationId,
    payloadKeyNotificationType,
  };

  static final Set<void Function(Map<String, Object>)> _listeners = {};
  static StreamSubscription<RemoteMessage>? _messageSubscription;
  static StreamSubscription<RemoteMessage>? _openedSubscription;

  static final _BoundedTimedSet _processed = _BoundedTimedSet(
    maxEntries: 256,
    ttl: const Duration(minutes: 5),
  );
  static final _BoundedTimedSet _opened = _BoundedTimedSet(
    maxEntries: 256,
    ttl: const Duration(milliseconds: 500),
  );

  static bool _initialized = false;
  static bool Function(Map<String, Object>)? _onOpen;
  static _PendingOpen? _pendingOpen;

  /// Callback navigasi role-aware. Harus mengembalikan true bila navigasi
  /// benar-benar dilakukan; false membuat payload disimpan untuk dicoba lagi
  /// setelah sesi/router siap.
  static bool Function(Map<String, Object>)? get onOpen => _onOpen;

  static set onOpen(bool Function(Map<String, Object>)? callback) {
    _onOpen = callback;
    if (callback != null) _flushPendingOpen();
  }

  /// Pasang stream listener foreground/tap. Idempoten — aman dipanggil ulang.
  static void initialize() {
    if (_initialized) return;
    try {
      _messageSubscription?.cancel();
      _openedSubscription?.cancel();
      _messageSubscription = FirebaseMessaging.onMessage.listen(
        (message) {
          unawaited(processForeground(message));
        },
        onError: (Object error) {
          debugPrint('[FCM] onMessage error: $error');
        },
      );
      _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
        handleTap,
        onError: (Object error) {
          debugPrint('[FCM] onMessageOpenedApp error: $error');
        },
      );
      _initialized = true;
    } catch (e) {
      _messageSubscription = null;
      _openedSubscription = null;
      _initialized = false;
      debugPrint('[FCM] initialize failed: $e');
    }
  }

  static void dispose() {
    _messageSubscription?.cancel();
    _openedSubscription?.cancel();
    _messageSubscription = null;
    _openedSubscription = null;
    _processed.clear();
    _opened.clear();
    _listeners.clear();
    _onOpen = null;
    _pendingOpen = null;
    _initialized = false;
  }

  static void addListener(void Function(Map<String, Object> payload) cb) {
    _listeners.add(cb);
  }

  static void removeListener(void Function(Map<String, Object> payload) cb) {
    _listeners.remove(cb);
  }

  /// Payload notifikasi saat app dilaunch dari terminated state.
  static void setInitialMessage(RemoteMessage? message) => handleTap(message);

  /// Tap notifikasi FCM (foreground/background/terminated).
  static void handleTap(RemoteMessage? message) {
    if (message == null) return;
    final keys = _identityKeys(message);
    if (keys.isNotEmpty && !_opened.add(keys)) return;
    _openPayload(parse(message), keys: keys);
  }

  /// Tap pada notifikasi lokal Android foreground.
  static void handleLocalTap(String? rawPayload) {
    if (rawPayload == null || rawPayload.isEmpty) return;
    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is! Map) return;
      final payload = <String, Object>{};
      decoded.forEach((key, value) {
        if (key is String && allowedDataKeys.contains(key) && value != null) {
          payload[key] = value.toString();
        }
      });
      final id = notificationIdOf(payload) ?? '';
      _openPayload(payload, keys: id.isEmpty ? const [] : ['nid:$id']);
    } catch (e) {
      debugPrint('[FCM] local tap payload invalid: $e');
    }
  }

  static void _openPayload(
    Map<String, Object> payload, {
    required Iterable<String> keys,
  }) {
    final callback = _onOpen;
    if (callback == null) {
      _pendingOpen = _PendingOpen(payload, keys.toList());
      return;
    }

    final navigated = callback(payload);
    if (!navigated) {
      _opened.remove(keys);
      _pendingOpen = _PendingOpen(payload, keys.toList());
      return;
    }

    AnalyticsService.notificationOpen(
      notificationId: notificationIdOf(payload),
    );
  }

  static void _flushPendingOpen() {
    final callback = _onOpen;
    final pending = _pendingOpen;
    if (callback == null || pending == null) return;

    final navigated = callback(pending.payload);
    if (!navigated) {
      _opened.remove(pending.keys);
      return;
    }

    _pendingOpen = null;
    AnalyticsService.notificationOpen(
      notificationId: notificationIdOf(pending.payload),
    );
  }

  /// Isolate background: parse-only, tanpa navigasi/UI/plugin analytics.
  static void processBackground(RemoteMessage message) {
    final payload = parse(message);
    debugPrint('[FCM] background notification: ${notificationIdOf(payload)}');
  }

  /// Proses pesan foreground: tampilkan notifikasi sistem Android sekali,
  /// lalu kirim payload generik ke listener/analytics.
  static Future<void> processForeground(RemoteMessage message) async {
    if (!_markProcessed(message)) return;
    await LocalNotificationService.showForeground(message);
    _dispatch(message);
  }

  /// Proses pesan tanpa menampilkan notifikasi sistem (backward compatible).
  static void process(RemoteMessage message) {
    if (!_markProcessed(message)) return;
    _dispatch(message);
  }

  static bool _markProcessed(RemoteMessage message) {
    final keys = _identityKeys(message);
    if (keys.isEmpty) return true;
    return _processed.add(keys);
  }

  static void _dispatch(RemoteMessage message) {
    final payload = parse(message);
    for (final listener in List.of(_listeners)) {
      try {
        listener(payload);
      } catch (e) {
        debugPrint('[FCM] listener error: $e');
      }
    }
    AnalyticsService.notificationReceived(
      notificationId: notificationIdOf(payload),
    );
  }

  static List<String> _identityKeys(RemoteMessage message) {
    final keys = <String>[];
    final messageId = message.messageId;
    if (messageId != null && messageId.isNotEmpty) keys.add('mid:$messageId');
    final id = message.data[payloadKeyNotificationId]?.toString();
    if (id != null && id.isNotEmpty) {
      keys.add('nid:$id');
      final type = message.data[payloadKeyNotificationType]?.toString() ?? '';
      keys.add('nid:$id:$type');
    }
    return keys;
  }

  /// Parsing payload: hanya ID dan jenis notifikasi, tanpa judul/isi/data sensitif.
  static Map<String, Object> parse(RemoteMessage message) {
    final data = <String, Object>{};
    for (final entry in message.data.entries) {
      if (!allowedDataKeys.contains(entry.key)) continue;
      if (entry.value is String ||
          entry.value is int ||
          entry.value is double) {
        data[entry.key] = entry.value as Object;
      }
    }
    return data;
  }

  static String? notificationIdOf(Map<String, Object> payload) =>
      payload[payloadKeyNotificationId]?.toString();
}

class _PendingOpen {
  const _PendingOpen(this.payload, this.keys);

  final Map<String, Object> payload;
  final List<String> keys;
}

/// Set dengan TTL dan batas ukuran agar dedupe tidak tumbuh tanpa batas.
class _BoundedTimedSet {
  _BoundedTimedSet({required this.maxEntries, required this.ttl});

  final int maxEntries;
  final Duration ttl;
  final Map<String, DateTime> _entries = <String, DateTime>{};

  bool add(Iterable<String> keys) {
    final now = DateTime.now();
    _prune(now);
    var duplicate = false;
    for (final key in keys) {
      if (_entries.containsKey(key)) duplicate = true;
      _entries[key] = now;
    }
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
    return !duplicate;
  }

  bool containsAny(Iterable<String> keys) {
    _prune(DateTime.now());
    return keys.any(_entries.containsKey);
  }

  void remove(Iterable<String> keys) {
    for (final key in keys) {
      _entries.remove(key);
    }
  }

  void clear() => _entries.clear();

  void _prune(DateTime now) {
    _entries.removeWhere((_, time) => now.difference(time) >= ttl);
  }
}
