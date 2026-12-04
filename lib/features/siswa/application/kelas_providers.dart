import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/paged_state.dart';
import '../../../shared/models/page_meta.dart';
import '../../../shared/application/paged_notifier.dart';
import '../../../shared/providers/core_providers.dart';
import '../data/kelas_repository.dart';
import '../data/models/kelas.dart';

// ---------------------------------------------------------------- Repository

final kelasRepositoryProvider = Provider<KelasRepository>(
  (ref) => KelasRepository(ref.watch(dioProvider)),
);

// ------------------------------------------------------- Kelas aktif (info)

/// `GET /siswa/kelas`. `refresh` untuk retry.
final kelasAktifProvider = FutureProvider.autoDispose<KelasAktifResult>(
  (ref) => ref.watch(kelasRepositoryProvider).kelasAktif(),
);

// ------------------------------------------------------- Teman sekelas

class KelasAnggotaNotifier extends PagedNotifier<KelasAnggota> {
  KelasAnggotaNotifier(this.kelasId);

  final int kelasId;
  String? q;

  void setQuery(String? value) {
    final normalized = (value == null || value.trim().isEmpty)
        ? null
        : value.trim();
    if (q == normalized) return;
    q = normalized;
    refresh();
  }

  @override
  Future<PagedResult<KelasAnggota>> fetchPage(
    int page, {
    CancelToken? cancelToken,
  }) =>
      ref
          .read(kelasRepositoryProvider)
          .temanSekelas(kelasId, q: q, page: page, cancelToken: cancelToken)
          .then((r) => PagedResult(items: r.items, meta: r.meta));
}

final kelasAnggotaProvider = NotifierProvider.autoDispose
    .family<KelasAnggotaNotifier, PagedState<KelasAnggota>, int>(
      KelasAnggotaNotifier.new,
    );

// ------------------------------------------------------- Absensi kelas

class KelasAbsensiState {
  const KelasAbsensiState({
    this.summary = const KelasAbsensi(),
    this.riwayat = const [],
    this.busy = false,
    this.error,
    this.tanggal,
  });

  final KelasAbsensi summary;
  final List<KelasAbsensiHari> riwayat;
  final bool busy;
  final String? error;
  final String? tanggal;

  KelasAbsensiState copyWith({
    KelasAbsensi? summary,
    List<KelasAbsensiHari>? riwayat,
    bool? busy,
    String? error,
    bool clearError = false,
    String? tanggal,
    bool clearTanggal = false,
  }) => KelasAbsensiState(
    summary: summary ?? this.summary,
    riwayat: riwayat ?? this.riwayat,
    busy: busy ?? this.busy,
    error: clearError ? null : (error ?? this.error),
    tanggal: clearTanggal ? null : (tanggal ?? this.tanggal),
  );
}

/// Rekap + riwayat absensi kelas (agregat). Pencegahan stale response:
/// hanya hasil request terbaru yang diterapkan; pergantian tanggal membatalkan
/// hasil request lama secara logis.
class KelasAbsensiNotifier extends Notifier<KelasAbsensiState> {
  KelasAbsensiNotifier(this.kelasId);

  final int kelasId;
  int _requestSequence = 0;

  @override
  KelasAbsensiState build() {
    Future.microtask(load);
    return const KelasAbsensiState();
  }

  String? get _tanggal => state.tanggal;

  Future<void> load() async {
    if (!ref.mounted) return;
    final sequence = ++_requestSequence;
    state = state.copyWith(busy: true, clearError: true);
    final repo = ref.read(kelasRepositoryProvider);
    try {
      // Jalankan kedua request secara paralel; sequence guard mencegah
      // response lama menimpa data tanggal terbaru.
      final results = await Future.wait([
        repo.absensiKelas(kelasId, tanggal: _tanggal),
        repo.absensiRiwayat(kelasId),
      ]);
      if (!ref.mounted || sequence != _requestSequence) return;
      state = state.copyWith(
        summary: results[0] as KelasAbsensi,
        riwayat: results[1] as List<KelasAbsensiHari>,
        busy: false,
      );
    } catch (e) {
      if (!ref.mounted || sequence != _requestSequence) return;
      state = state.copyWith(busy: false, error: e.toString());
    }
  }

  /// Pergantian tanggal absensi kelas (format YYYY-MM-DD atau null = semua).
  Future<void> setTanggal(String? tanggal) async {
    if (!ref.mounted) return;
    if (tanggal == state.tanggal) return;
    state = tanggal == null
        ? state.copyWith(clearTanggal: true)
        : state.copyWith(tanggal: tanggal);
    await load();
  }
}

final kelasAbsensiProvider = NotifierProvider.autoDispose
    .family<KelasAbsensiNotifier, KelasAbsensiState, int>(
      KelasAbsensiNotifier.new,
    );
