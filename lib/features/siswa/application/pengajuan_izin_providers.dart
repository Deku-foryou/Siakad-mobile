import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/application/paged_notifier.dart';
import '../../../shared/data/paged_state.dart';
import '../../../shared/models/page_meta.dart';
import '../../../shared/providers/core_providers.dart';
import '../data/models/pengajuan_izin.dart';
import '../data/pengajuan_izin_repository.dart';

final pengajuanIzinRepositoryProvider = Provider<PengajuanIzinRepository>(
  (ref) => PengajuanIzinRepository(ref.watch(dioProvider)),
);

class PengajuanIzinNotifier extends PagedNotifier<PengajuanIzin> {
  String? status;

  void setStatus(String? value) {
    if (status == value) return;
    status = value;
    refresh();
  }

  @override
  Future<PagedResult<PengajuanIzin>> fetchPage(
    int page, {
    CancelToken? cancelToken,
  }) =>
      ref
          .read(pengajuanIzinRepositoryProvider)
          .daftar(status: status, page: page, cancelToken: cancelToken)
          .then((r) => PagedResult(items: r.items, meta: r.meta));
}

final pengajuanIzinProvider =
    NotifierProvider.autoDispose<
      PengajuanIzinNotifier,
      PagedState<PengajuanIzin>
    >(PengajuanIzinNotifier.new);

final pengajuanIzinDetailProvider = FutureProvider.autoDispose
    .family<PengajuanIzin, int>(
      (ref, id) => ref.watch(pengajuanIzinRepositoryProvider).detail(id),
    );
