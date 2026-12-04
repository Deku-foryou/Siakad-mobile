import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siakad_mobile/features/siswa/application/kelas_providers.dart';
import 'package:siakad_mobile/features/siswa/data/kelas_repository.dart';
import 'package:siakad_mobile/features/siswa/data/models/kelas.dart';
import 'package:siakad_mobile/shared/models/page_meta.dart';

class FakeKelasRepository extends KelasRepository {
  FakeKelasRepository() : super(Dio());

  // ---------- teman sekelas ----------
  int temanCalls = 0;
  @override
  Future<PagedResult<KelasAnggota>> temanSekelas(
    int kelasId, {
    String? q,
    int page = 1,
    int perPage = 15,
    CancelToken? cancelToken,
  }) async {
    temanCalls++;
    final base = page == 1 ? 0 : 15;
    return PagedResult<KelasAnggota>(
      items: [
        for (var i = 1; i <= 3; i++)
          KelasAnggota(id: base + i, nama: 'Siswa ${base + i}'),
      ],
      meta: PageMeta(
        currentPage: page,
        perPage: perPage,
        lastPage: 2,
        total: 6,
        from: base + 1,
        to: base + 3,
      ),
    );
  }

  // ---------- absensi kelas ----------
  String? lastTanggal;
  Completer<KelasAbsensi>? slowFirst;
  bool _usedSlow = false;
  int absensiCalls = 0;

  @override
  Future<KelasAbsensi> absensiKelas(
    int kelasId, {
    String? tanggal,
    String? dari,
    String? sampai,
  }) async {
    absensiCalls++;
    lastTanggal = tanggal;
    if (slowFirst != null && !_usedSlow) {
      _usedSlow = true;
      return slowFirst!.future; // satu request lambat
    }
    return KelasAbsensi(hadir: tanggal == null ? 0 : 99, total: 100);
  }

  @override
  Future<List<KelasAbsensiHari>> absensiRiwayat(
    int kelasId, {
    String? dari,
    String? sampai,
  }) async => const [];
}

ProviderContainer containerWith(FakeKelasRepository repo) => ProviderContainer(
  overrides: [kelasRepositoryProvider.overrideWithValue(repo)],
);

Future<void> pump() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  test('KelasAnggotaNotifier: pagination + filter nama', () async {
    final repo = FakeKelasRepository();
    final c = containerWith(repo);
    addTearDown(c.dispose);
    c.listen(kelasAnggotaProvider(99), (_, _) {});

    final notifier = c.read(kelasAnggotaProvider(99).notifier);
    await pump();

    var state = c.read(kelasAnggotaProvider(99));
    expect(state.items, hasLength(3));
    expect(state.hasMore, isTrue);

    await notifier.loadMore();
    state = c.read(kelasAnggotaProvider(99));
    expect(state.items, hasLength(6));
    expect(state.page, 2);

    notifier.setQuery('Siswa 1');
    await pump();
    expect(notifier.q, 'Siswa 1');
  });

  test('KelasAbsensiNotifier: pergantian tanggal memicu reload', () async {
    final repo = FakeKelasRepository();
    final c = containerWith(repo);
    addTearDown(c.dispose);
    c.listen(kelasAbsensiProvider(99), (_, _) {});

    final notifier = c.read(kelasAbsensiProvider(99).notifier);
    await pump();
    expect(c.read(kelasAbsensiProvider(99)).summary.hadir, 0);

    await notifier.setTanggal('2026-11-17');
    expect(repo.lastTanggal, '2026-11-17');
    expect(c.read(kelasAbsensiProvider(99)).summary.hadir, 99);
    expect(c.read(kelasAbsensiProvider(99)).tanggal, '2026-11-17');

    await notifier.setTanggal(null);
    expect(repo.lastTanggal, isNull);
    expect(c.read(kelasAbsensiProvider(99)).tanggal, isNull);
  });

  test(
    'KelasAbsensiNotifier: response lama tidak menimpa data tanggal terbaru',
    () async {
      final repo = FakeKelasRepository();
      final c = containerWith(repo);
      addTearDown(c.dispose);
      c.listen(kelasAbsensiProvider(99), (_, _) {});

      final notifier = c.read(kelasAbsensiProvider(99).notifier);
      await pump(); // initial load selesai

      final slow = Completer<KelasAbsensi>();
      repo.slowFirst = slow;

      final first = notifier.load(); // request lama (lambat) dgn tanggal lama
      await notifier.setTanggal('2026-11-17'); // request terbaru (cepat)
      slow.complete(const KelasAbsensi(hadir: -1, total: -1)); // response basi
      await first;
      await pump();

      final state = c.read(kelasAbsensiProvider(99));
      // Hasil request terbaru yang berlaku; response lama diabaikan.
      expect(state.summary.hadir, 99);
      expect(state.tanggal, '2026-11-17');
    },
  );
}
