import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siakad_mobile/core/network/retry_interceptor.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter({
    required this.succeedOnCall,
    this.throwType = DioExceptionType.connectionError,
    this.status = 200,
  });

  int calls = 0;
  final int succeedOnCall;
  final DioExceptionType throwType;
  final int status;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    if (calls < succeedOnCall && status == 200) {
      throw DioException(requestOptions: options, type: throwType, error: 'x');
    }
    if (status != 200) {
      return ResponseBody.fromString(
        '{"x":1}',
        status,
        headers: const {
          'content-type': ['application/json'],
        },
      );
    }
    return ResponseBody.fromString(
      '{"ok":true}',
      200,
      headers: const {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Adapter adapter, {int maxRetries = 2}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'http://t.local',
      validateStatus: (s) => s != null && s >= 200 && s < 400,
    ),
  )..httpClientAdapter = adapter;
  dio.interceptors.add(
    RetryInterceptor(dio, maxRetries: maxRetries, baseDelay: Duration.zero),
  );
  return dio;
}

void main() {
  test('GET retry sekali pada transient network lalu sukses', () async {
    final a = _Adapter(succeedOnCall: 2);
    final dio = _dio(a);
    final r = await dio.get<dynamic>('/x');
    expect(a.calls, 2);
    expect((r.data as Map)['ok'], true);
  });

  test('GET bounded maxRetries lalu error', () async {
    final a = _Adapter(succeedOnCall: 99);
    final dio = _dio(a, maxRetries: 2);
    await expectLater(
      () => dio.get<dynamic>('/x'),
      throwsA(isA<DioException>()),
    );
    expect(a.calls, 3); // 1 + 2 retry
  });

  test('POST TIDAK di-retry', () async {
    final a = _Adapter(succeedOnCall: 99);
    final dio = _dio(a);
    await expectLater(
      () => dio.post<dynamic>('/x'),
      throwsA(isA<DioException>()),
    );
    expect(a.calls, 1);
  });

  test('HTTP 4xx TIDAK di-retry', () async {
    final a = _Adapter(succeedOnCall: 1, status: 422);
    final dio = _dio(a);
    await expectLater(
      () => dio.get<dynamic>('/x'),
      throwsA(isA<DioException>()),
    );
    expect(a.calls, 1);
  });

  test('receiveTimeout TIDAK di-retry', () async {
    final a = _Adapter(
      succeedOnCall: 99,
      throwType: DioExceptionType.receiveTimeout,
    );
    final dio = _dio(a);
    await expectLater(
      () => dio.get<dynamic>('/x'),
      throwsA(isA<DioException>()),
    );
    expect(a.calls, 1);
  });
}
