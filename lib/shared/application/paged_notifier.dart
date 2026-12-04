import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../shared/models/page_meta.dart';
import '../data/paged_state.dart';

/// Base controller untuk list paginated read-only.
///
/// Subclass menyediakan [fetchPage]; filter disimpan pada field subclass.
/// State: item terkumpul + meta halaman terakhir + busy/refreshing/error.
///
/// 8A: request in-flight dibatalkan saat refresh/loadMore baru atau dispose,
/// sehingga tidak ada stale-response overwrite / wasted work. Cancellation
/// tidak menghasilkan error UI dan tidak memicu retry.
abstract class PagedNotifier<T> extends Notifier<PagedState<T>> {
  int _requestSequence = 0;
  CancelToken? _activeToken;

  @override
  PagedState<T> build() {
    ref.onDispose(_cancelActive);
    // Muat halaman pertama setelah build selesai.
    Future.microtask(refresh);
    return const PagedState();
  }

  Future<PagedResult<T>> fetchPage(int page, {CancelToken? cancelToken});

  CancelToken _beginRequest() {
    _cancelActive();
    final token = CancelToken();
    _activeToken = token;
    return token;
  }

  void _cancelActive() {
    final token = _activeToken;
    _activeToken = null;
    if (token != null && !token.isCancelled) {
      token.cancel('paged_notifier_disposed_or_replaced');
    }
  }

  bool _isCancellation(Object e) {
    if (e is DioException) return e.type == DioExceptionType.cancel;
    return false;
  }

  Future<void> refresh() async {
    final sequence = ++_requestSequence;
    final token = _beginRequest();
    state = state.copyWith(refreshing: true, clearError: true);
    try {
      final result = await fetchPage(1, cancelToken: token);
      if (!ref.mounted || sequence != _requestSequence) return;
      state = PagedState<T>(items: result.items, meta: result.meta, page: 1);
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.cancelled) return; // no UI error
      if (!ref.mounted || sequence != _requestSequence) return;
      state = state.copyWith(refreshing: false, busy: false, error: e.message);
    } catch (e) {
      if (_isCancellation(e)) return; // no UI error, no retry
      if (!ref.mounted || sequence != _requestSequence) return;
      state = state.copyWith(
        refreshing: false,
        busy: false,
        error: 'Terjadi kesalahan. Silakan coba lagi.',
      );
    }
  }

  Future<void> loadMore() async {
    if (state.busy || state.refreshing || !state.hasMore) return;
    final sequence = ++_requestSequence;
    final token = _beginRequest();
    state = state.copyWith(busy: true, clearError: true);
    try {
      final next = state.page + 1;
      final result = await fetchPage(next, cancelToken: token);
      if (!ref.mounted || sequence != _requestSequence) return;
      state = state.copyWith(
        items: [...state.items, ...result.items],
        meta: result.meta,
        page: next,
        busy: false,
      );
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.cancelled) return;
      if (!ref.mounted || sequence != _requestSequence) return;
      state = state.copyWith(busy: false, error: e.message);
    } catch (e) {
      if (_isCancellation(e)) return;
      if (!ref.mounted || sequence != _requestSequence) return;
      state = state.copyWith(
        busy: false,
        error: 'Terjadi kesalahan. Silakan coba lagi.',
      );
    }
  }
}
