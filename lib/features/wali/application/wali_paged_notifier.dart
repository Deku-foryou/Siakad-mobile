import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../../../shared/models/page_meta.dart';
import '../../../shared/data/paged_state.dart';

/// Paged notifier versi family untuk konteks anak (`siswaId` via konstruktor —
/// pola family Riverpod 3).
///
/// Setiap nilai `siswaId` menghasilkan instance notifier terpisah, sehingga
/// data anak A TIDAK PERNAH tercampur dengan anak B, dan state lama otomatis
/// dilepas (autoDispose) saat tidak ada yang menonton.
abstract class WaliPagedNotifier<Item> extends Notifier<PagedState<Item>> {
  WaliPagedNotifier(this.siswaId);

  final int siswaId;
  int _requestSequence = 0;
  CancelToken? _activeToken;

  @override
  PagedState<Item> build() {
    ref.onDispose(_cancelActive);
    Future.microtask(refresh);
    return const PagedState();
  }

  Future<({List<Item> items, PageMeta? meta})> fetchPage(int page, {CancelToken? cancelToken});

  CancelToken _beginRequest() {
    _cancelActive();
    final token = CancelToken();
    _activeToken = token;
    return token;
  }

  void _cancelActive() {
    final token = _activeToken;
    _activeToken = null;
    if (token != null && !token.isCancelled) token.cancel('disposed_or_replaced');
  }

  bool _isCancellation(Object e) => e is DioException && e.type == DioExceptionType.cancel;

  Future<void> refresh() async {
    final sequence = ++_requestSequence;
    final token = _beginRequest();
    state = state.copyWith(refreshing: true, clearError: true);
    try {
      final result = await fetchPage(1, cancelToken: token);
      if (!ref.mounted || sequence != _requestSequence) return;
      state = PagedState<Item>(items: result.items, meta: result.meta, page: 1);
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.cancelled) return;
      if (!ref.mounted || sequence != _requestSequence) return;
      state = state.copyWith(refreshing: false, busy: false, error: e.message);
    } catch (e) {
      if (_isCancellation(e)) return;
      if (!ref.mounted || sequence != _requestSequence) return;
      state = state.copyWith(refreshing: false, busy: false, error: 'Terjadi kesalahan. Silakan coba lagi.');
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
      state = state.copyWith(items: [...state.items, ...result.items], meta: result.meta, page: next, busy: false);
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.cancelled) return;
      if (!ref.mounted || sequence != _requestSequence) return;
      state = state.copyWith(busy: false, error: e.message);
    } catch (e) {
      if (_isCancellation(e)) return;
      if (!ref.mounted || sequence != _requestSequence) return;
      state = state.copyWith(busy: false, error: 'Terjadi kesalahan. Silakan coba lagi.');
    }
  }
}
