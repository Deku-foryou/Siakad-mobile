import 'package:flutter_test/flutter_test.dart';
import 'package:siakad_mobile/features/siswa/data/models/kelas.dart';

void main() {
  group('KelasInfo.fromJson', () {
    test('mem-parsing field lengkap + nested', () {
      final k = KelasInfo.fromJson(const {
        'id': 99,
        'nama': 'X-IPA-1',
        'tingkat': 'X',
        'jenis': 'induk',
        'rombel': 1,
        'tahun_ajaran': {'id': 10, 'nama': 'TA-2026/2027'},
        'semester': {'id': 11, 'nama': 'Ganjil'},
        'jurusan': {'id': 1, 'nama': 'IPA'},
        'wali_kelas': {'id': 7, 'nama': 'Pak Budi'},
        'jumlah_siswa': 32,
      });
      expect(k.id, 99);
      expect(k.nama, 'X-IPA-1');
      expect(k.tingkat, 'X');
      expect(k.rombel, '1');
      expect(k.tahunAjaranNama, 'TA-2026/2027');
      expect(k.semesterNama, 'Ganjil');
      expect(k.jurusanNama, 'IPA');
      expect(k.waliKelasNama, 'Pak Budi');
      expect(k.waliKelasId, 7);
      expect(k.jumlahSiswa, 32);
    });

    test('field opsional null-safe', () {
      final k = KelasInfo.fromJson(const {'id': '5', 'nama': 'X'});
      expect(k.id, 5);
      expect(k.tingkat, isNull);
      expect(k.waliKelasNama, isNull);
      expect(k.jumlahSiswa, 0);
    });
  });

  group('KelasAktifResult.fromJson', () {
    test('konteks + kelas + terdaftar', () {
      final r = KelasAktifResult.fromJson(const {
        'konteks': {
          'valid': true,
          'tahun_ajaran': {'id': 10, 'nama': 'TA'},
          'semester': {'id': 11, 'nama': 'Ganjil'},
        },
        'kelas': [
          {'id': 99, 'nama': 'X-IPA-1'},
        ],
        'terdaftar': true,
      });
      expect(r.terdaftar, isTrue);
      expect(r.konteks.valid, isTrue);
      expect(r.konteks.tahunAjaranNama, 'TA');
      expect(r.konteks.semesterNama, 'Ganjil');
      expect(r.kelas, hasLength(1));
      expect(r.pertama?.id, 99);
      expect(r.kosong, isFalse);
    });

    test('kelas kosong (belum terdaftar)', () {
      final r = KelasAktifResult.fromJson(const {
        'konteks': {'valid': true},
        'kelas': <Map<String, dynamic>>[],
        'terdaftar': false,
      });
      expect(r.kosong, isTrue);
      expect(r.pertama, isNull);
      expect(r.terdaftar, isFalse);
    });
  });

  group('KelasAnggota.fromJson', () {
    test('hanya field aman', () {
      final a = KelasAnggota.fromJson(const {
        'id': 1001,
        'nama': 'Siswa A',
        'foto': 'https://x/f.jpg',
        // field sensitif seharusnya tidak dipakai:
        'telepon': '0811',
        'alamat': 'Jl. X',
      });
      expect(a.nama, 'Siswa A');
      expect(a.foto, 'https://x/f.jpg');
      expect(a.id, 1001);
    });
  });

  group('KelasAbsensi.fromJson', () {
    test('agregat + persen + tanggal', () {
      final a = KelasAbsensi.fromJson(const {
        'total': 30,
        'hadir': 24,
        'sakit': 3,
        'izin': 2,
        'alpha': 1,
        'persen_hadir': '80,0%',
        'jumlah_siswa': 32,
        'tanggal': '2026-11-17',
      });
      expect(a.total, 30);
      expect(a.hadir, 24);
      expect(a.sakit, 3);
      expect(a.izin, 2);
      expect(a.alpha, 1);
      expect(a.persenHadir, '80,0%');
      expect(a.jumlahSiswa, 32);
      expect(a.tanggal, '2026-11-17');
    });
  });

  group('KelasAbsensiHari.fromJson', () {
    test('baris riwayat per tanggal', () {
      final h = KelasAbsensiHari.fromJson(const {
        'tanggal': '2026-11-17',
        'total': 30,
        'hadir': 24,
        'sakit': 3,
        'izin': 2,
        'alpha': 1,
        'persen_hadir': '80,0%',
      });
      expect(h.tanggal, '2026-11-17');
      expect(h.hadir, 24);
      expect(h.alpha, 1);
    });
  });
}
