import '../../../../core/utils/json_cast.dart';

/// Pengajuan izin/sakit siswa. Read-only di sisi siswa.
class PengajuanIzin {
  const PengajuanIzin({
    required this.id,
    required this.jenis,
    required this.tanggalMulai,
    required this.tanggalSelesai,
    required this.keterangan,
    required this.status,
    this.dibatalkan = false,
    this.kelasNama,
    this.siswaNama,
    this.diajukanPada,
    this.diperiksaPada,
    this.diperiksaOleh,
    this.catatanPemeriksa,
    this.alasanPenolakan,
    this.lampiran = const [],
    this.riwayat = const [],
  });

  final int id;
  final String jenis; // sakit | izin
  final String tanggalMulai; // YYYY-MM-DD
  final String tanggalSelesai;
  final String keterangan;
  final String status; // menunggu | disetujui | ditolak
  final bool dibatalkan;
  final String? kelasNama;
  final String? siswaNama;
  final String? diajukanPada;
  final String? diperiksaPada;
  final String? diperiksaOleh;
  final String? catatanPemeriksa;
  final String? alasanPenolakan;
  final List<PengajuanLampiran> lampiran;
  final List<PengajuanRiwayat> riwayat;

  bool get menunggu => status == 'menunggu' && !dibatalkan;

  factory PengajuanIzin.fromJson(Map<String, dynamic> json) {
    final kelas = json['kelas'];
    final siswa = json['siswa'];
    return PengajuanIzin(
      id: JsonCast.intOrNull(json['id']) ?? 0,
      jenis: (json['jenis'] ?? '').toString(),
      tanggalMulai: (json['tanggal_mulai'] ?? '').toString(),
      tanggalSelesai: (json['tanggal_selesai'] ?? '').toString(),
      keterangan: (json['keterangan'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      dibatalkan: JsonCast.boolOrNull(json['dibatalkan']) ?? false,
      kelasNama: kelas is Map ? kelas['nama']?.toString() : null,
      siswaNama: siswa is Map ? siswa['nama']?.toString() : null,
      diajukanPada: json['diajukan_pada']?.toString(),
      diperiksaPada: json['diperiksa_pada']?.toString(),
      diperiksaOleh: json['diperiksa_oleh']?.toString(),
      catatanPemeriksa: json['catatan_pemeriksa']?.toString(),
      alasanPenolakan: json['alasan_penolakan']?.toString(),
      lampiran: json['lampiran'] is List
          ? (json['lampiran'] as List)
                .whereType<Map>()
                .map(
                  (e) =>
                      PengajuanLampiran.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
      riwayat: json['riwayat'] is List
          ? (json['riwayat'] as List)
                .whereType<Map>()
                .map(
                  (e) =>
                      PengajuanRiwayat.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
    );
  }
}

class PengajuanLampiran {
  const PengajuanLampiran({
    required this.id,
    required this.namaAsli,
    required this.mime,
    required this.ukuran,
  });

  final int id;
  final String namaAsli;
  final String mime;
  final int ukuran;

  factory PengajuanLampiran.fromJson(Map<String, dynamic> json) =>
      PengajuanLampiran(
        id: JsonCast.intOrNull(json['id']) ?? 0,
        namaAsli: (json['nama_asli'] ?? '').toString(),
        mime: (json['mime'] ?? '').toString(),
        ukuran: JsonCast.intOrNull(json['ukuran']) ?? 0,
      );
}

class PengajuanRiwayat {
  const PengajuanRiwayat({
    required this.aksi,
    this.statusSebelum,
    this.statusSesudah,
    this.olehPeran,
    this.catatan,
    this.dibuatPada,
  });

  final String aksi;
  final String? statusSebelum;
  final String? statusSesudah;
  final String? olehPeran;
  final String? catatan;
  final String? dibuatPada;

  factory PengajuanRiwayat.fromJson(Map<String, dynamic> json) =>
      PengajuanRiwayat(
        aksi: (json['aksi'] ?? '').toString(),
        statusSebelum: json['status_sebelum']?.toString(),
        statusSesudah: json['status_sesudah']?.toString(),
        olehPeran: json['oleh_peran']?.toString(),
        catatan: json['catatan']?.toString(),
        dibuatPada: json['dibuat_pada']?.toString(),
      );
}
