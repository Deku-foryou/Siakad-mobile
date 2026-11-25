import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siakad_mobile/core/fcm/fcm_device_token_repository.dart';
import 'package:siakad_mobile/core/notifications/fcm_notification_handler.dart';

import '../../fakes/fake_http_client_adapter.dart';

void main() {
  RemoteMessage message(
    Map<String, dynamic> data, {
    String? messageId = 'msg-1',
  }) => RemoteMessage(
    messageId: messageId,
    data: data,
    notification: const RemoteNotification(title: 'Judul', body: 'Isi privat'),
  );

  setUp(() {
    FcmNotificationHandler.dispose();
  });

  tearDown(() {
    FcmNotificationHandler.dispose();
  });

  test('parse payload hanya ID dan jenis, tanpa title/body/data sensitif', () {
    final payload = FcmNotificationHandler.parse(
      message({
        FcmNotificationHandler.payloadKeyNotificationId: '42',
        FcmNotificationHandler.payloadKeyNotificationType: 'pengumuman',
        'nisn': '0012345678',
      }),
    );

    expect(payload.keys, {
      FcmNotificationHandler.payloadKeyNotificationId,
      FcmNotificationHandler.payloadKeyNotificationType,
    });
    expect(payload[FcmNotificationHandler.payloadKeyNotificationId], '42');
    expect(payload.containsKey('nisn'), isFalse);
    expect(
      payload.containsKey(FcmNotificationHandler.payloadKeyTitle),
      isFalse,
    );
    expect(payload.containsKey(FcmNotificationHandler.payloadKeyBody), isFalse);
  });

  test('handleTap meneruskan payload ke onOpen, tidak di background', () {
    Map<String, Object>? opened;
    var backgroundCalls = 0;
    FcmNotificationHandler.onOpen = (payload) {
      opened = payload;
      return true;
    };
    FcmNotificationHandler.addListener((_) => backgroundCalls++);

    FcmNotificationHandler.handleTap(
      message({FcmNotificationHandler.payloadKeyNotificationId: '42'}),
    );
    expect(opened, isNotNull);
    expect(FcmNotificationHandler.notificationIdOf(opened!), '42');

    FcmNotificationHandler.processBackground(
      message({FcmNotificationHandler.payloadKeyNotificationId: '99'}),
    );
    expect(backgroundCalls, 0);
    expect(FcmNotificationHandler.notificationIdOf(opened!), '42');
  });

  test('pesan foreground duplikat tidak memicu listener dua kali', () {
    var calls = 0;
    FcmNotificationHandler.addListener((_) => calls++);

    final duplicated = message({
      FcmNotificationHandler.payloadKeyNotificationId: '42',
    }, messageId: 'duplicate-foreground');
    FcmNotificationHandler.process(duplicated);
    FcmNotificationHandler.process(duplicated);

    expect(calls, 1);
  });

  test('tanpa messageId dedupe memakai notification_id', () {
    var calls = 0;
    FcmNotificationHandler.addListener((_) => calls++);

    final payload = {
      FcmNotificationHandler.payloadKeyNotificationId: 'tanpa-mid',
    };
    FcmNotificationHandler.process(message(payload, messageId: null));
    FcmNotificationHandler.process(message(payload, messageId: ''));

    expect(calls, 1);
  });

  test('payload sama dengan messageId berbeda tidak diproses ulang', () {
    var calls = 0;
    FcmNotificationHandler.addListener((_) => calls++);

    final payload = {
      FcmNotificationHandler.payloadKeyNotificationId: 'resend',
      FcmNotificationHandler.payloadKeyNotificationType: 'pengumuman',
    };
    FcmNotificationHandler.process(message(payload, messageId: 'mid-1'));
    FcmNotificationHandler.process(message(payload, messageId: 'mid-2'));

    expect(calls, 1);
  });

  test('tap duplikat tidak membuka detail dua kali', () {
    var calls = 0;
    FcmNotificationHandler.onOpen = (_) {
      calls++;
      return true;
    };

    final duplicated = message({
      FcmNotificationHandler.payloadKeyNotificationId: '42',
    }, messageId: 'duplicate-tap');
    FcmNotificationHandler.handleTap(duplicated);
    FcmNotificationHandler.handleTap(duplicated);

    expect(calls, 1);
  });

  test(
    'initial message dan opened app untuk pesan sama hanya dibuka sekali',
    () {
      var calls = 0;
      FcmNotificationHandler.onOpen = (_) {
        calls++;
        return true;
      };

      final duplicated = message({
        FcmNotificationHandler.payloadKeyNotificationId: 'initial',
      }, messageId: 'initial-1');
      FcmNotificationHandler.setInitialMessage(duplicated);
      FcmNotificationHandler.handleTap(duplicated);

      expect(calls, 1);
    },
  );

  test('tap sah dapat dibuka kembali setelah jendela dedupe berlalu', () async {
    var calls = 0;
    FcmNotificationHandler.onOpen = (_) {
      calls++;
      return true;
    };

    final duplicated = message({
      FcmNotificationHandler.payloadKeyNotificationId: 'reopen',
    }, messageId: 'reopen-1');
    FcmNotificationHandler.handleTap(duplicated);
    await Future<void>.delayed(const Duration(milliseconds: 550));
    FcmNotificationHandler.handleTap(duplicated);

    expect(calls, 2);
  });

  test(
    'onOpen gagal menyimpan payload dan diputar ulang saat callback siap',
    () {
      final opened = <String>[];
      FcmNotificationHandler.handleTap(
        message({
          FcmNotificationHandler.payloadKeyNotificationId: 'pending',
        }, messageId: 'pending-1'),
      );

      FcmNotificationHandler.onOpen = (payload) {
        opened.add(FcmNotificationHandler.notificationIdOf(payload) ?? '');
        return true;
      };

      expect(opened, ['pending']);
    },
  );

  test('listener yang sama tidak dipasang dua kali', () {
    var calls = 0;
    void listener(Map<String, Object> _) => calls++;
    FcmNotificationHandler.addListener(listener);
    FcmNotificationHandler.addListener(listener);

    FcmNotificationHandler.process(
      message({
        FcmNotificationHandler.payloadKeyNotificationId: 'listener',
      }, messageId: 'listener-1'),
    );

    expect(calls, 1);
  });

  test('dispose membersihkan onOpen', () {
    FcmNotificationHandler.onOpen = (_) => true;
    FcmNotificationHandler.dispose();
    expect(FcmNotificationHandler.onOpen, isNull);
  });

  test('setInitialMessage tanpa payload tidak memanggil onOpen', () {
    var calls = 0;
    FcmNotificationHandler.onOpen = (_) {
      calls++;
      return true;
    };

    FcmNotificationHandler.setInitialMessage(null);
    expect(calls, 0);
  });

  test('tap notifikasi lokal memakai payload generik', () {
    final opened = <String>[];
    FcmNotificationHandler.onOpen = (payload) {
      opened.add(FcmNotificationHandler.notificationIdOf(payload) ?? '');
      return true;
    };

    FcmNotificationHandler.handleLocalTap(
      '{"notification_id":"local-1","notification_type":"rapor","body":"privat"}',
    );

    expect(opened, ['local-1']);
  });

  test('initialize idempoten walau dipanggil berulang', () {
    FcmNotificationHandler.initialize();
    FcmNotificationHandler.initialize();
    expect(() => FcmNotificationHandler.dispose(), returnsNormally);
  });

  test(
    'repository mengirim POST/DELETE ke endpoint FCM dengan body benar',
    () async {
      final adapter = FakeHttpClientAdapter()
        ..respondJson(200, {'success': true})
        ..respondJson(200, {'success': true});
      final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1'))
        ..httpClientAdapter = adapter;
      final repo = FcmDeviceTokenRepository(dio);

      await repo.register(
        token: 'token-abc',
        platform: 'android',
        appVersion: '1.2.3',
      );
      await repo.unregister(token: 'token-abc');

      expect(adapter.requests.map((r) => r.path), [
        '/devices/fcm-token',
        '/devices/fcm-token',
      ]);
      expect(adapter.requests.first.method, 'POST');
      expect(adapter.requests.first.data, {
        'fcm_token': 'token-abc',
        'platform': 'android',
        'app_version': '1.2.3',
      });
      expect(adapter.requests.last.method, 'DELETE');
      expect(adapter.requests.last.data, {'fcm_token': 'token-abc'});
    },
  );
}
