import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siakad_mobile/app/theme/app_theme.dart';
import 'package:siakad_mobile/features/siswa/application/kelas_providers.dart';
import 'package:siakad_mobile/features/siswa/data/kelas_repository.dart';
import 'package:siakad_mobile/features/siswa/presentation/akademik/siswa_kelas_page.dart';

import '../../../fakes/path_adapter.dart';

Widget wrap(KelasRepository repo, {Size size = const Size(360, 800)}) {
  return ProviderScope(
    overrides: [kelasRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp(theme: AppTheme.light, home: const SiswaKelasPage()),
  );
}

KelasRepository repo(Map<String, (int, Map<String, dynamic>)> overrides) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1'));
  dio.httpClientAdapter = PathAdapter(overrides: overrides);
  return KelasRepository(dio);
}

void main() {
  testWidgets('empty state bila siswa belum terdaftar kelas aktif', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrap(
        repo({
          '/siswa/kelas': (
            200,
            {
              'success': true,
              'message': 'Berhasil',
              'data': {
                'konteks': {'valid': true},
                'kelas': <Map<String, dynamic>>[],
                'terdaftar': false,
              },
            },
          ),
        }),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum Terdaftar di Kelas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menampilkan info kelas, wali, absensi, teman sekelas', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      wrap(
        repo({
          '/siswa/kelas': (
            200,
            {
              'success': true,
              'message': 'Berhasil',
              'data': {
                'konteks': {
                  'valid': true,
                  'tahun_ajaran': {'id': 10, 'nama': 'TA-2026/2027'},
                  'semester': {'id': 11, 'nama': 'Ganjil'},
                },
                'kelas': [
                  {
                    'id': 99,
                    'nama': 'X-IPA-1',
                    'tingkat': 'X',
                    'tahun_ajaran': {'id': 10, 'nama': 'TA-2026/2027'},
                    'semester': {'id': 11, 'nama': 'Ganjil'},
                    'wali_kelas': {'id': 7, 'nama': 'Pak Budi'},
                    'jumlah_siswa': 2,
                  },
                ],
                'terdaftar': true,
              },
            },
          ),
          '/siswa/kelas/99/siswa': (
            200,
            {
              'success': true,
              'message': 'Berhasil',
              'data': {
                'kelas': {'id': 99, 'nama': 'X-IPA-1'},
                'jumlah': 1,
                'items': [
                  {'id': 1002, 'nama': 'Siswa Teman', 'foto': null},
                ],
              },
              'meta': {
                'current_page': 1,
                'per_page': 15,
                'last_page': 1,
                'total': 1,
                'from': 1,
                'to': 1,
              },
            },
          ),
          '/siswa/kelas/99/absensi': (
            200,
            {
              'success': true,
              'message': 'Berhasil',
              'data': {
                'kelas': {'id': 99, 'nama': 'X-IPA-1'},
                'ringkasan': {
                  'total': 1,
                  'hadir': 1,
                  'sakit': 0,
                  'izin': 0,
                  'alpha': 0,
                  'persen_hadir': '100,0%',
                  'jumlah_siswa': 2,
                },
              },
            },
          ),
          '/siswa/kelas/99/absensi/riwayat': (
            200,
            {
              'success': true,
              'message': 'Berhasil',
              'data': {
                'kelas': {'id': 99, 'nama': 'X'},
                'riwayat': [],
              },
            },
          ),
        }),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('X-IPA-1'), findsWidgets);
    // header
    expect(find.text('RUANG BELAJAR'), findsOneWidget);
    expect(find.text('X'), findsWidgets); // badge tingkat
    // kelas info grid
    expect(find.text('Tingkat'.toUpperCase()), findsOneWidget);
    expect(find.text('Rombel'.toUpperCase()), findsOneWidget);
    expect(find.text('Tahun Ajaran'.toUpperCase()), findsWidgets);
    expect(find.text('Semester'.toUpperCase()), findsWidgets);
    expect(find.text('Jumlah Siswa'.toUpperCase()), findsOneWidget);
    // wali kelas compact
    expect(find.text('Pak Budi'), findsOneWidget);
    expect(find.text('WALI KELAS'), findsOneWidget);
    // absensi 4 indikator
    expect(find.text('Absensi kelas'), findsOneWidget);
    expect(find.text('Hadir'), findsOneWidget);
    expect(find.text('Sakit'), findsOneWidget);
    expect(find.text('Izin'), findsOneWidget);
    expect(find.text('Alpa'), findsOneWidget);
    // teman sekelas compact: count + lihat semua, list belum terbuka
    expect(find.text('Teman sekelas'), findsOneWidget);
    expect(find.text('2 siswa'), findsWidgets);
    expect(find.text('Lihat semua (2)'), findsOneWidget);
    expect(find.text('Siswa Teman'), findsNothing);
    expect(tester.takeException(), isNull);

    // buka daftar
    await tester.ensureVisible(find.text('Lihat semua (2)'));
    await tester.tap(find.text('Lihat semua (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Siswa Teman'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // ---- Responsive + nama panjang + grid ----

  final kelasOverrides = <String, (int, Map<String, dynamic>)>{
    '/siswa/kelas': (
      200,
      {
        'success': true,
        'message': 'Berhasil',
        'data': {
          'konteks': {
            'valid': true,
            'tahun_ajaran': {
              'id': 10,
              'nama': 'Tahun Ajaran 2026/2027 Semester Panjang',
            },
            'semester': {'id': 11, 'nama': 'Semester Ganjil 2026'},
          },
          'kelas': [
            {
              'id': 99,
              'nama': 'Kelas XII Ilmu Pengetahuan Alam 1 Akselerasi',
              'tingkat': 'XII',
              'jenis': 'induk',
              'rombel': '1',
              'tahun_ajaran': {
                'id': 10,
                'nama': 'Tahun Ajaran 2026/2027 Semester Panjang',
              },
              'semester': {'id': 11, 'nama': 'Semester Ganjil 2026'},
              'jurusan': {
                'id': 1,
                'nama': 'Ilmu Pengetahuan Alam dan Matematika',
              },
              'wali_kelas': {'id': 7, 'nama': 'Dr. Budi Santoso, S.Pd., M.Pd.'},
              'jumlah_siswa': 36,
            },
          ],
          'terdaftar': true,
        },
      },
    ),
    '/siswa/kelas/99/siswa': (
      200,
      {
        'success': true,
        'message': 'Berhasil',
        'data': {
          'kelas': {'id': 99, 'nama': 'X'},
          'jumlah': 0,
          'items': [],
        },
        'meta': {'current_page': 1, 'per_page': 15, 'last_page': 1, 'total': 0},
      },
    ),
    '/siswa/kelas/99/absensi': (
      200,
      {
        'success': true,
        'message': 'Berhasil',
        'data': {
          'kelas': {'id': 99, 'nama': 'X'},
          'ringkasan': {
            'total': 0,
            'hadir': 0,
            'sakit': 0,
            'izin': 0,
            'alpha': 0,
            'jumlah_siswa': 36,
          },
        },
      },
    ),
    '/siswa/kelas/99/absensi/riwayat': (
      200,
      {
        'success': true,
        'message': 'Berhasil',
        'data': {
          'kelas': {'id': 99, 'nama': 'X'},
          'riwayat': [],
        },
      },
    ),
  };

  testWidgets(
    'layar kecil 320x568: tidak ada overflow, teks panjang membungkus',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(wrap(repo(kelasOverrides)));
      await tester.pumpAndSettle();

      expect(
        find.text('Kelas XII Ilmu Pengetahuan Alam 1 Akselerasi'),
        findsOneWidget,
      );
      expect(
        find.text('Tahun Ajaran 2026/2027 Semester Panjang'),
        findsWidgets,
      );
      expect(find.text('Ilmu Pengetahuan Alam dan Matematika'), findsWidgets);
      expect(tester.takeException(), isNull); // tidak ada BOTTOM OVERFLOWED
    },
  );

  testWidgets('layar besar web lebar: tidak ada overflow, grid 2 kolom', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrap(repo(kelasOverrides)));
    await tester.pumpAndSettle();

    expect(find.text('Tingkat'.toUpperCase()), findsOneWidget);
    expect(find.text('Hadir'), findsOneWidget);
    expect(find.text('Alpa'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty state teman sekelas ketika daftar kosong', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrap(repo(kelasOverrides)));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Lihat semua (36)'));
    await tester.tap(find.text('Lihat semua (36)'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak Ada Teman Sekelas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
