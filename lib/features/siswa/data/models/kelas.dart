import '../../../../core/utils/json_cast.dart';

/// Info kelas (rombel) aktif siswa — `GET /siswa/kelas`.
class KelasInfo {
  const KelasInfo({
    required this.id,
    required this.nama,
    this.tingkat,
    this.jenis,
    this.rombel,
    this.tahunAjaranNama,
    this.semesterNama,
    this.jurusanNama,
    this.waliKelasNama,
    this.waliKelasId,
    this.jumlahSiswa = 0,
  });

  final int id;
  final String nama;
  final String? tingkat;
  final String? jenis;
  final String? rombel;
  final String? tahunAjaranNama;
  final String? semesterNama;
  final String? jurusanNama;
  final String? waliKelasNama;
  final int? waliKelasId;
  final int jumlahSiswa;

  factory KelasInfo.fromJson(Map<String, dynamic> json) {
    final tahunAjaran = json['tahun_ajaran'];
    final semester = json['semester'];
    final jurusan = json['jurusan'];
    final wali = json['wali_kelas'];
    return KelasInfo(
      id: JsonCast.intOrNull(json['id']) ?? 0,
      nama: (json['nama'] ?? '').toString(),
      tingkat: json['tingkat']?.toString(),
      jenis: json['jenis']?.toString(),
      rombel: json['rombel']?.toString(),
      tahunAjaranNama: tahunAjaran is Map
          ? tahunAjaran['nama']?.toString()
          : null,
      semesterNama: semester is Map ? semester['nama']?.toString() : null,
      jurusanNama: jurusan is Map ? jurusan['nama']?.toString() : null,
      waliKelasNama: wali is Map ? wali['nama']?.toString() : null,
      waliKelasId: wali is Map ? JsonCast.intOrNull(wali['id']) : null,
      jumlahSiswa: JsonCast.intOrNull(json['jumlah_siswa']) ?? 0,
    );
  }
}

/// Konteks akademik aktif (tahun ajaran + semester).
class KelasKonteks {
  const KelasKonteks({
    this.valid = false,
    this.tahunAjaranNama,
    this.semesterNama,
  });

  final bool valid;
  final String? tahunAjaranNama;
  final String? semesterNama;

  factory KelasKonteks.fromJson(Map<String, dynamic> json) {
    final ta = json['tahun_ajaran'];
    final sem = json['semester'];
    return KelasKonteks(
      valid: JsonCast.boolOrNull(json['valid']) ?? false,
      tahunAjaranNama: ta is Map ? ta['nama']?.toString() : null,
      semesterNama: sem is Map ? sem['nama']?.toString() : null,
    );
  }
}

/// `GET /siswa/kelas` response.
class KelasAktifResult {
  const KelasAktifResult({
    this.konteks = const KelasKonteks(),
    this.kelas = const [],
    this.terdaftar = false,
  });

  final KelasKonteks konteks;
  final List<KelasInfo> kelas;
  final bool terdaftar;

  bool get kosong => kelas.isEmpty;
  KelasInfo? get pertama => kelas.isEmpty ? null : kelas.first;

  factory KelasAktifResult.fromJson(Map<String, dynamic> json) {
    final konteks = json['konteks'];
    final list = json['kelas'];
    return KelasAktifResult(
      konteks: konteks is Map
          ? KelasKonteks.fromJson(Map<String, dynamic>.from(konteks))
          : const KelasKonteks(),
      kelas: list is List
          ? list
                .whereType<Map>()
                .map((e) => KelasInfo.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      terdaftar: JsonCast.boolOrNull(json['terdaftar']) ?? false,
    );
  }
}

/// Teman sekelas (field aman saja).
class KelasAnggota {
  const KelasAnggota({this.id, required this.nama, this.foto});

  final int? id;
  final String nama;
  final String? foto;

  factory KelasAnggota.fromJson(Map<String, dynamic> json) => KelasAnggota(
    id: JsonCast.intOrNull(json['id']),
    nama: (json['nama'] ?? '').toString(),
    foto: json['foto']?.toString(),
  );
}

/// Agregat absensi kelas untuk tanggal/rentang terpilih.
class KelasAbsensi {
  const KelasAbsensi({
    this.total = 0,
    this.hadir = 0,
    this.sakit = 0,
    this.izin = 0,
    this.alpha = 0,
    this.persenHadir,
    this.jumlahSiswa = 0,
    this.tanggal,
    this.dari,
    this.sampai,
  });

  final int total;
  final int hadir;
  final int sakit;
  final int izin;
  final int alpha;
  final String? persenHadir;
  final int jumlahSiswa;
  final String? tanggal;
  final String? dari;
  final String? sampai;

  factory KelasAbsensi.fromJson(Map<String, dynamic> json) => KelasAbsensi(
    total: JsonCast.intOrNull(json['total']) ?? 0,
    hadir: JsonCast.intOrNull(json['hadir']) ?? 0,
    sakit: JsonCast.intOrNull(json['sakit']) ?? 0,
    izin: JsonCast.intOrNull(json['izin']) ?? 0,
    alpha: JsonCast.intOrNull(json['alpha']) ?? 0,
    persenHadir: json['persen_hadir']?.toString(),
    jumlahSiswa: JsonCast.intOrNull(json['jumlah_siswa']) ?? 0,
    tanggal: json['tanggal']?.toString(),
    dari: json['dari']?.toString(),
    sampai: json['sampai']?.toString(),
  );
}

/// Satu baris riwayat absensi kelas per tanggal (agregat).
class KelasAbsensiHari {
  const KelasAbsensiHari({
    required this.tanggal,
    this.total = 0,
    this.hadir = 0,
    this.sakit = 0,
    this.izin = 0,
    this.alpha = 0,
    this.persenHadir,
  });

  final String tanggal;
  final int total;
  final int hadir;
  final int sakit;
  final int izin;
  final int alpha;
  final String? persenHadir;

  factory KelasAbsensiHari.fromJson(Map<String, dynamic> json) =>
      KelasAbsensiHari(
        tanggal: (json['tanggal'] ?? '').toString(),
        total: JsonCast.intOrNull(json['total']) ?? 0,
        hadir: JsonCast.intOrNull(json['hadir']) ?? 0,
        sakit: JsonCast.intOrNull(json['sakit']) ?? 0,
        izin: JsonCast.intOrNull(json['izin']) ?? 0,
        alpha: JsonCast.intOrNull(json['alpha']) ?? 0,
        persenHadir: json['persen_hadir']?.toString(),
      );
}
