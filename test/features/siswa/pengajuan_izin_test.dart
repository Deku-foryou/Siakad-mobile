import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siakad_mobile/app/theme/app_theme.dart';
import 'package:siakad_mobile/features/siswa/application/pengajuan_izin_providers.dart';
import 'package:siakad_mobile/features/siswa/data/models/pengajuan_izin.dart';
import 'package:siakad_mobile/features/siswa/data/pengajuan_izin_repository.dart';
import 'package:siakad_mobile/features/siswa/presentation/akademik/pengajuan_izin_section.dart';

import '../../fakes/path_adapter.dart';

void main() {
  group('PengajuanIzin.fromJson', () {
    test('parse field + lampiran + riwayat + alasan', () {
      final p = PengajuanIzin.fromJson(const {
        'id': 5,
        'jenis': 'sakit',
        'tanggal_mulai': '2026-12-01',
        'tanggal_selesai': '2026-12-02',
        'keterangan': 'Demam',
        'status': 'ditolak',
        'dibatalkan': false,
        'kelas': {'id': 99, 'nama': 'X-IPA-1'},
        'siswa': {'id': 1, 'nama': 'Siswa A'},
        'alasan_penolakan': 'Tidak lengkap',
        'lampiran': [
          {
            'id': 1,
            'nama_asli': 'surat.pdf',
            'mime': 'application/pdf',
            'ukuran': 1000,
          },
        ],
        'riwayat': [
          {
            'aksi': 'ditolak',
            'status_sesudah': 'ditolak',
            'oleh_peran': 'guru',
          },
        ],
      });
      expect(p.id, 5);
      expect(p.jenis, 'sakit');
      expect(p.status, 'ditolak');
      expect(p.alasanPenolakan, 'Tidak lengkap');
      expect(p.kelasNama, 'X-IPA-1');
      expect(p.siswaNama, 'Siswa A');
      expect(p.lampiran, hasLength(1));
      expect(p.riwayat, hasLength(1));
      expect(p.menunggu, isFalse);
    });

    test('menunggu true bila status menunggu & !dibatalkan', () {
      final p = PengajuanIzin.fromJson(const {
        'id': 1,
        'jenis': 'izin',
        'tanggal_mulai': 'x',
        'tanggal_selesai': 'y',
        'keterangan': '',
        'status': 'menunggu',
        'dibatalkan': false,
      });
      expect(p.menunggu, isTrue);
    });
  });

  group('PengajuanIzinRepository', () {
    PengajuanIzinRepository repo(Map<String, (int, Map<String, dynamic>)> o) {
      final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1'));
      dio.httpClientAdapter = PathAdapter(overrides: o);
      return PengajuanIzinRepository(dio);
    }

    test('ajukan POST multipart tanpa siswa_id', () async {
      final r = repo({
        'POST /siswa/pengajuan-izin': (
          201,
          {
            'success': true,
            'message': 'ok',
            'data': {
              'pengajuan': {
                'id': 9,
                'jenis': 'sakit',
                'tanggal_mulai': '2026-12-01',
                'tanggal_selesai': '2026-12-01',
                'keterangan': 'x',
                'status': 'menunggu',
              },
            },
          },
        ),
      });
      final p = await r.ajukan(
        jenis: 'sakit',
        tanggalMulai: '2026-12-01',
        tanggalSelesai: '2026-12-01',
        keterangan: 'x',
      );
      expect(p.id, 9);
      expect(p.status, 'menunggu');
    });

    test('daftar paginated', () async {
      final r = repo({
        '/siswa/pengajuan-izin': (
          200,
          {
            'success': true,
            'message': 'ok',
            'data': [
              {
                'id': 1,
                'jenis': 'izin',
                'tanggal_mulai': 'a',
                'tanggal_selesai': 'b',
                'keterangan': '',
                'status': 'menunggu',
              },
            ],
            'meta': {
              'current_page': 1,
              'per_page': 15,
              'last_page': 1,
              'total': 1,
            },
          },
        ),
      });
      final res = await r.daftar();
      expect(res.items, hasLength(1));
      expect(res.meta?.total, 1);
    });

    test('error dinormalisasi', () async {
      final r = repo({
        'POST /siswa/pengajuan-izin': (
          422,
          {
            'success': false,
            'message': 'Tanggal selesai tidak boleh sebelum tanggal mulai.',
          },
        ),
      });
      expect(
        () => r.ajukan(
          jenis: 'sakit',
          tanggalMulai: '2026-12-02',
          tanggalSelesai: '2026-12-01',
          keterangan: 'x',
        ),
        throwsA(isA<Exception>()),
      );
    });
  });

  testWidgets('PengajuanIzinSection: + Ajukan Izin + Pengajuan Saya + empty', (
    tester,
  ) async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test.local/api/v1'));
    dio.httpClientAdapter = PathAdapter(
      overrides: {
        '/siswa/pengajuan-izin': (
          200,
          {
            'success': true,
            'message': 'ok',
            'data': <dynamic>[],
            'meta': {
              'current_page': 1,
              'per_page': 15,
              'last_page': 1,
              'total': 0,
            },
          },
        ),
      },
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pengajuanIzinRepositoryProvider.overrideWithValue(
            PengajuanIzinRepository(dio),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: PengajuanIzinSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('+ Ajukan Izin'), findsOneWidget);
    expect(find.text('Pengajuan Saya'), findsOneWidget);
    expect(find.text('Belum Ada Pengajuan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
