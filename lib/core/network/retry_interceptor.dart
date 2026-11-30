import 'package:dio/dio.dart';

/// Retry SELEKTIF untuk permintaan GET yang idempotent (OPTIMIZED resilience).
///
/// Aturan keamanan (tidak boleh menggandakan mutasi / mengubah business logic):
/// - HANYA method `GET`.
/// - HANYA gagalan jaringan transient TANPA respons HTTP (`connectionTimeout`,
///   `connectionError`, `sendTimeout`); **tidak** retry `receiveTimeout`
///   (server mungkin sudah memproses), **tidak** retry HTTP 4xx/5xx,
///   **tidak** retry `cancel`, **tidak** retry 401/403/422.
/// - Bukan mutasi: POST/PUT/PATCH/DELETE **tidak pernah** di-retry.
/// - Bounded: `maxRetries`, exponential backoff; hormati `CancelToken`.
class RetryInterceptor extends Interceptor {
  RetryInterceptor(
    this._dio, {
    this.maxRetries = 2,
    this.baseDelay = const Duration(milliseconds: 200),
  });

  final Dio _dio;
  final int maxRetries;
  final Duration baseDelay;

  static const String _retryCountKey = 'siakad.retry_count';

  bool _shouldRetry(DioException err) {
    if (err.requestOptions.method.toUpperCase() != 'GET') return false;
    if (err.response != null) {
      return false; // HTTP response diterima -> tidak retry
    }
    if (err.requestOptions.cancelToken?.isCancelled ?? false) return false;
    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.connectionError ||
        err.type == DioExceptionType.sendTimeout;
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (!_shouldRetry(err)) {
      handler.next(err);
      return;
    }

    final attempts = err.requestOptions.extra[_retryCountKey] as int? ?? 0;
    if (attempts >= maxRetries) {
      handler.next(err);
      return;
    }

    if (err.requestOptions.cancelToken?.isCancelled ?? false) {
      handler.next(err);
      return;
    }

    final options = err.requestOptions..extra[_retryCountKey] = attempts + 1;

    // Exponential backoff; batalkan jika request dibatalkan sementara menunggu.
    await Future<void>.delayed(baseDelay * (1 << attempts));
    if (options.cancelToken?.isCancelled ?? false) {
      handler.next(err);
      return;
    }

    try {
      final response = await _dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (e) {
      handler.next(e);
    } catch (_) {
      handler.next(err);
    }
  }
}
