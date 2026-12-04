import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/application/paged_notifier.dart';
import '../../../shared/data/paged_state.dart';
import '../../../shared/models/page_meta.dart';
import '../../../shared/providers/core_providers.dart';
import '../data/models/pengajuan_izin.dart';
import '../data/pengajuan_izin_wali_repository.dart';

final pengajuanIzinWaliRepositoryProvider =
    Provider<PengajuanIzinWaliRepository>(
      (ref) => PengajuanIzinWaliRepository(ref.watch(dioProvider)),
    );

class PengajuanIzinWaliNotifier extends PagedNotifier<PengajuanIzin> {
  String? status = 'menunggu';
  String? dari;
  String? sampai;

  void setStatus(String? value) {
    if (status == value) return;
    status = value;
    refresh();
  }

  void setRange(String? d, String? s) {
    dari = d;
    sampai = s;
    refresh();
  }

  @override
  Future<PagedResult<PengajuanIzin>> fetchPage(
    int page, {
    CancelToken? cancelToken,
  }) =>
      ref
          .read(pengajuanIzinWaliRepositoryProvider)
          .daftar(
            status: status,
            dari: dari,
            sampai: sampai,
            page: page,
            cancelToken: cancelToken,
          )
          .then((r) => PagedResult(items: r.items, meta: r.meta));
}

final pengajuanIzinWaliProvider =
    NotifierProvider.autoDispose<
      PengajuanIzinWaliNotifier,
      PagedState<PengajuanIzin>
    >(PengajuanIzinWaliNotifier.new);

final pengajuanIzinWaliDetailProvider = FutureProvider.autoDispose
    .family<PengajuanIzin, int>(
      (ref, id) => ref.watch(pengajuanIzinWaliRepositoryProvider).detail(id),
    );
