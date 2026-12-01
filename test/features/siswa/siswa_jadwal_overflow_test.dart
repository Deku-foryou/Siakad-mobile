import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siakad_mobile/app/theme/app_theme.dart';
import 'package:siakad_mobile/features/siswa/application/siswa_providers.dart';
import 'package:siakad_mobile/features/siswa/data/models/beranda.dart';
import 'package:siakad_mobile/features/siswa/presentation/akademik/siswa_jadwal_page.dart';

const _konteks = KonteksAkademik(
  valid: true,
  tahunAjaranNama: 'TA-2026/2027',
  semesterNama: 'Ganjil',
);

JadwalItem _item({
  int? jamKe,
  String? mulai,
  String? selesai,
  String mapelNama = 'Matematika',
  String? guruNama = 'Pak Guru',
}) {
  return JadwalItem(
    hari: 1,
    namaHari: 'Senin',
    jamKe: jamKe,
    mulai: mulai,
    selesai: selesai,
    mapelId: 1,
    mapelNama: mapelNama,
    guruId: 1,
    guruNama: guruNama,
    kelasId: 1,
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required JadwalResponse data,
  required Size size,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.view.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [jadwalProvider.overrideWith((ref, args) async => data)],
      child: MaterialApp(theme: AppTheme.light, home: const SiswaJadwalPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const sizes = [
    Size(320, 568),
    Size(360, 800),
    Size(393, 852),
    Size(430, 932),
  ];

  testWidgets('tidak ada overflow + konten utuh pada skenario pendek', (
    tester,
  ) async {
    final data = JadwalResponse(
      namaHari: 'Senin',
      konteks: _konteks,
      jadwal: [
        _item(jamKe: 1, mulai: '07:00', selesai: '07:45'),
        _item(jamKe: 9, mulai: '11:30', selesai: '12:15', mapelNama: 'Biologi'),
        _item(jamKe: null, mulai: '07.00 WIB', selesai: '07.45 WIB'),
        _item(jamKe: 12, mulai: null, selesai: null, guruNama: null),
      ],
    );

    for (final size in sizes) {
      await _pump(tester, data: data, size: size);
      expect(tester.takeException(), isNull, reason: '$size');
      expect(find.text('Jam 1'), findsOneWidget);
      expect(find.text('Jam 9'), findsOneWidget);
      expect(find.text('Biologi'), findsOneWidget);
      expect(find.text('Pak Guru'), findsWidgets);
      expect(find.text('07.00 WIB'), findsOneWidget);
      expect(find.text('07.45 WIB'), findsOneWidget);
    }
  });

  testWidgets('tidak ada overflow + teks panjang tidak terpotong', (
    tester,
  ) async {
    const longMapel =
        'Bahasa Indonesia dan Sastra Wacana Panjang Sangat Panjang Nama Mata Pelajaran';
    const longGuru =
        'Bapak Guru dengan Nama yang Sangat Panjang Sekali dan Jabatan Kepala Kelompok';
    final data = JadwalResponse(
      namaHari: 'Senin',
      konteks: _konteks,
      jadwal: [
        _item(
          jamKe: 10,
          mulai: '07:00',
          selesai: '07:45',
          mapelNama: longMapel,
          guruNama: longGuru,
        ),
      ],
    );

    for (final size in sizes) {
      for (final scale in [1.0, 1.5, 2.0]) {
        await _pump(tester, data: data, size: size, textScale: scale);
        expect(tester.takeException(), isNull, reason: '$size scale=$scale');
        expect(find.text(longMapel), findsOneWidget);
        expect(find.text(longGuru), findsOneWidget);
        expect(find.text('Jam 10'), findsOneWidget);
        expect(find.text('07:00'), findsOneWidget);
        expect(find.text('07:45'), findsOneWidget);
      }
    }
  });

  testWidgets('tidak ada overflow pada banyak jadwal', (tester) async {
    final data = JadwalResponse(
      namaHari: 'Senin',
      konteks: _konteks,
      jadwal: List.generate(
        30,
        (i) => _item(
          jamKe: i + 1,
          mulai: '07:00',
          selesai: '07:45',
          mapelNama: 'Mapel ${i + 1}',
          guruNama: 'Guru ${i + 1}',
        ),
      ),
    );

    await _pump(tester, data: data, size: const Size(360, 800));
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Mapel 30'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Mapel 30'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
