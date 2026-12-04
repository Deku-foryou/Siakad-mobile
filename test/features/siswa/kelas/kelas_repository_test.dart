import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siakad_mobile/features/siswa/data/kelas_repository.dart';

import '../../../fakes/path_adapter.dart';

KelasRepository repo(Map<String, (int, Map<String, dynamic>)> overrides) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1'));
  dio.httpClientAdapter = PathAdapter(overrides: overrides);
  return KelasRepository(dio);
}

void main() {
  test('kelasAktif membaca GET /siswa/kelas', () async {
    final r = repo({
      '/siswa/kelas': (
        200,
        {
          'success': true,
          'message': 'Berhasil',
          'data': {
            'konteks': {'valid': true},
            'kelas': [
              {'id': 99, 'nama': 'X-IPA-1', 'jumlah_siswa': 2},
            ],
            'terdaftar': true,
          },
        },
      ),
    });
    final res = await r.kelasAktif();
    expect(res.pertama?.id, 99);
    expect(res.pertama?.jumlahSiswa, 2);
  });

  test('kelas(99) membaca nested kelas', () async {
    final r = repo({
      '/siswa/kelas/99': (
        200,
        {
          'success': true,
          'message': 'Berhasil',
          'data': {
            'kelas': {'id': 99, 'nama': 'X-IPA-1'},
          },
        },
      ),
    });
    final k = await r.kelas(99);
    expect(k.nama, 'X-IPA-1');
  });

  test('temanSekelas membaca items + meta pagination', () async {
    final r = repo({
      '/siswa/kelas/99/siswa': (
        200,
        {
          'success': true,
          'message': 'Berhasil',
          'data': {
            'kelas': {'id': 99, 'nama': 'X'},
            'jumlah': 2,
            'items': [
              {'id': 1001, 'nama': 'Siswa A', 'foto': null},
              {'id': 1002, 'nama': 'Siswa B', 'foto': null},
            ],
          },
          'meta': {
            'current_page': 1,
            'per_page': 15,
            'last_page': 1,
            'total': 2,
            'from': 1,
            'to': 2,
          },
        },
      ),
    });
    final res = await r.temanSekelas(99);
    expect(res.items, hasLength(2));
    expect(res.meta?.total, 2);
    expect(res.meta?.hasMore, isFalse);
  });

  test('absensiKelas membaca ringkasan agregat', () async {
    final r = repo({
      '/siswa/kelas/99/absensi': (
        200,
        {
          'success': true,
          'message': 'Berhasil',
          'data': {
            'kelas': {'id': 99, 'nama': 'X'},
            'ringkasan': {
              'total': 30,
              'hadir': 24,
              'sakit': 3,
              'izin': 2,
              'alpha': 1,
              'persen_hadir': '80,0%',
              'jumlah_siswa': 32,
              'tanggal': '2026-11-17',
            },
          },
        },
      ),
    });
    final a = await r.absensiKelas(99, tanggal: '2026-11-17');
    expect(a.hadir, 24);
    expect(a.tanggal, '2026-11-17');
  });

  test('absensiRiwayat membaca list per tanggal', () async {
    final r = repo({
      '/siswa/kelas/99/absensi/riwayat': (
        200,
        {
          'success': true,
          'message': 'Berhasil',
          'data': {
            'kelas': {'id': 99, 'nama': 'X'},
            'riwayat': [
              {
                'tanggal': '2026-11-17',
                'total': 30,
                'hadir': 24,
                'sakit': 3,
                'izin': 2,
                'alpha': 1,
              },
            ],
          },
        },
      ),
    });
    final list = await r.absensiRiwayat(99);
    expect(list, hasLength(1));
    expect(list.first.hadir, 24);
  });

  test('error backend dinormalisasi ApiException', () async {
    final r = repo({
      '/siswa/kelas/99': (
        404,
        {
          'success': false,
          'message': 'Kelas tidak ditemukan.',
          'code': 'KELAS_NOT_FOUND',
        },
      ),
    });
    expect(() => r.kelas(99), throwsA(isA<Exception>()));
  });
}
