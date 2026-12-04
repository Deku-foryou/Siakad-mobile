import '../../../../core/utils/json_cast.dart';

/// Model untuk profil & beranda siswa (`GET /siswa/profil`, `GET /siswa/beranda`).
class KelasAktif {
  const KelasAktif({
    required this.id,
    required this.nama,
    this.tingkat,
    this.jenis,
    this.rombel,
    this.jurusanNama,
    this.waliNama,
  });

  final int id;
  final String nama;
  final String? tingkat;
  final String? jenis;
  final String? rombel;

  /// Nama jurusan kelas (`kelas.jurusan.nama`), bila tersedia.
  final String? jurusanNama;

  /// Nama wali kelas (`kelas.wali.nama`, guru), bila tersedia.
  final String? waliNama;

  factory KelasAktif.fromJson(Map<String, dynamic> json) => KelasAktif(
    id: JsonCast.intOrNull(json['id']) ?? 0,
    nama: (json['nama'] ?? '').toString(),
    tingkat: json['tingkat']?.toString(),
    jenis: json['jenis']?.toString(),
    rombel: json['rombel']?.toString(),
    jurusanNama: _namaDari(json['jurusan']),
    waliNama: _namaDari(json['wali']),
  );

  static String? _namaDari(Object? raw) {
    if (raw is Map) {
      final nama = raw['nama']?.toString();
      if (nama != null && nama.trim().isNotEmpty) return nama;
    }
    return null;
  }
}

class KonteksAkademik {
  const KonteksAkademik({
    required this.valid,
    this.peringatan = const [],
    this.tahunAjaranId,
    this.tahunAjaranNama,
    this.semesterId,
    this.semesterNama,
  });

  final bool valid;
  final List<String> peringatan;
  final int? tahunAjaranId;
  final String? tahunAjaranNama;
  final int? semesterId;
  final String? semesterNama;

  factory KonteksAkademik.fromJson(Map<String, dynamic> json) {
    final ta = json['tahun_ajaran'];
    final semester = json['semester'];
    final peringatanRaw = json['peringatan'];
    return KonteksAkademik(
      valid: JsonCast.boolOrNull(json['valid']) ?? false,
      peringatan: peringatanRaw is List
          ? peringatanRaw.map((e) => e.toString()).toList()
          : const [],
      tahunAjaranId: (ta is Map ? JsonCast.intOrNull(ta['id']) : null),
      tahunAjaranNama: ta is Map ? ta['nama']?.toString() : null,
      semesterId: (semester is Map ? JsonCast.intOrNull(semester['id']) : null),
      semesterNama: semester is Map ? semester['nama']?.toString() : null,
    );
  }
}

/// Profil siswa — `GET /siswa/profil`.
///
/// Seluruh field sesuai sumber Laravel (`ProfilSiswaComponent` + `Siswa`).
/// Field pribadi/keluarga bersifat opsional; null/'' berarti "Belum diisi".
/// NIK sudah tersamarkan di server (`***-****-****-XXXX`).
/// Tidak ada password/token/credential di model ini.
class ProfilSiswa {
  const ProfilSiswa({
    required this.id,
    required this.nis,
    required this.nama,
    this.nisn,
    this.nik,
    this.jenisKelamin,
    this.tempatLahir,
    this.tanggalLahir,
    this.agama,
    this.tahunMasuk,
    this.asalSekolah,
    this.status,
    this.alamat,
    this.teleponSiswa,
    this.email,
    this.namaAyah,
    this.teleponAyah,
    this.namaIbu,
    this.teleponIbu,
    this.namaWali,
    this.teleponWali,
    this.teleponOrtu,
    this.fotoUrl,
    this.kelas = const [],
    this.konteks = const KonteksAkademik(valid: false),
    required this.akunUsername,
    this.akunWajibGantiPassword = false,
  });

  final int id;
  final String? nisn;
  final String nis;
  final String nama;

  /// NIK tersamarkan (`***-****-****-XXXX`) atau null bila kosong.
  final String? nik;

  final String? jenisKelamin;
  final String? tempatLahir;

  /// Tanggal lahir ISO `YYYY-MM-DD`; formatting tampilan di UI.
  final String? tanggalLahir;

  final String? agama;
  final int? tahunMasuk;
  final String? asalSekolah;
  final String? status;
  final String? alamat;
  final String? teleponSiswa;
  final String? email;
  final String? namaAyah;
  final String? teleponAyah;
  final String? namaIbu;
  final String? teleponIbu;
  final String? namaWali;
  final String? teleponWali;
  final String? teleponOrtu;

  /// URL foto profil (storage public) atau null bila tidak ada.
  final String? fotoUrl;

  final List<KelasAktif> kelas;

  /// Konteks akademik aktif (tahun ajaran/semester), selaras Laravel.
  final KonteksAkademik konteks;

  final String akunUsername;
  final bool akunWajibGantiPassword;

  /// Nama jurusan unik dari seluruh kelas aktif (urut alfabet).
  List<String> get jurusanList {
    final names =
        kelas
            .map((k) => k.jurusanNama)
            .whereType<String>()
            .where((n) => n.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return names;
  }

  /// Nama wali kelas unik dari seluruh kelas aktif (urut alfabet).
  List<String> get waliKelasList {
    final names =
        kelas
            .map((k) => k.waliNama)
            .whereType<String>()
            .where((n) => n.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return names;
  }

  /// True bila salah satu kontak orang tua/wali terisi (selaras Laravel).
  bool get punyaKontakOrangTua =>
      _isi(namaAyah) ||
      _isi(teleponAyah) ||
      _isi(namaIbu) ||
      _isi(teleponIbu) ||
      _isi(namaWali) ||
      _isi(teleponWali) ||
      _isi(teleponOrtu);

  static bool _isi(String? v) => v != null && v.trim().isNotEmpty;

  factory ProfilSiswa.fromJson(Map<String, dynamic> json) {
    final kelasRaw = json['kelas'];
    final akun = json['akun'];
    return ProfilSiswa(
      id: JsonCast.intOrNull(json['id']) ?? 0,
      nisn: _str(json['nisn']),
      nis: _str(json['nis']) ?? '',
      nama: _str(json['nama']) ?? '',
      nik: _str(json['nik']),
      jenisKelamin: _str(json['jenis_kelamin']),
      tempatLahir: _str(json['tempat_lahir']),
      tanggalLahir: _str(json['tanggal_lahir']),
      agama: _str(json['agama']),
      tahunMasuk: JsonCast.intOrNull(json['tahun_masuk']),
      asalSekolah: _str(json['asal_sekolah']),
      status: _str(json['status']),
      alamat: _str(json['alamat']),
      teleponSiswa: _str(json['telepon_siswa']),
      email: _str(json['email']),
      namaAyah: _str(json['nama_ayah']),
      teleponAyah: _str(json['telepon_ayah']),
      namaIbu: _str(json['nama_ibu']),
      teleponIbu: _str(json['telepon_ibu']),
      namaWali: _str(json['nama_wali']),
      teleponWali: _str(json['telepon_wali']),
      teleponOrtu: _str(json['telepon_ortu']),
      fotoUrl: _str(json['foto_url']),
      kelas: kelasRaw is List
          ? kelasRaw
                .whereType<Map>()
                .map((e) => KelasAktif.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      konteks: json['konteks'] is Map
          ? KonteksAkademik.fromJson(
              Map<String, dynamic>.from(json['konteks'] as Map),
            )
          : const KonteksAkademik(valid: false),
      akunUsername: akun is Map ? (akun['username'] ?? '-').toString() : '-',
      akunWajibGantiPassword:
          akun is Map &&
          (JsonCast.boolOrNull(akun['wajib_ganti_password']) ?? false),
    );
  }

  /// String aman: null/'' -> null; trim; non-string -> toString.
  static String? _str(Object? v) {
    if (v == null) return null;
    final s = v.toString().trim();
    return s.isEmpty ? null : s;
  }
}

/// `GET /siswa/beranda` — identitas + konteks + kelas + jadwal hari ini.
class BerandaSiswa {
  const BerandaSiswa({
    this.siswaId,
    this.nisn,
    this.nis,
    this.nama,
    this.tahunMasuk,
    this.status,
    required this.akunUsername,
    this.akunWajibGantiPassword = false,
    required this.konteks,
    required this.kelas,
    this.namaHari,
    this.jadwalHariIni = const [],
  });

  final int? siswaId;
  final String? nisn;
  final String? nis;
  final String? nama;
  final int? tahunMasuk;
  final String? status;
  final String akunUsername;
  final bool akunWajibGantiPassword;
  final KonteksAkademik konteks;
  final List<KelasAktif> kelas;
  final String? namaHari;
  final List<JadwalItem> jadwalHariIni;

  factory BerandaSiswa.fromJson(Map<String, dynamic> json) {
    final siswa = json['siswa'];
    final akun = json['akun'];
    final kelasRaw = json['kelas'];
    final jadwalRaw = json['jadwal_hari_ini'];
    return BerandaSiswa(
      siswaId: (siswa is Map ? JsonCast.intOrNull(siswa['id']) : null),
      nisn: siswa is Map ? siswa['nisn']?.toString() : null,
      nis: siswa is Map ? siswa['nis']?.toString() : null,
      nama: siswa is Map ? siswa['nama']?.toString() : null,
      tahunMasuk: (siswa is Map
          ? JsonCast.intOrNull(siswa['tahun_masuk'])
          : null),
      status: siswa is Map ? siswa['status']?.toString() : null,
      akunUsername: akun is Map ? (akun['username'] ?? '-').toString() : '-',
      akunWajibGantiPassword:
          akun is Map &&
          (JsonCast.boolOrNull(akun['wajib_ganti_password']) ?? false),
      konteks: json['konteks'] is Map
          ? KonteksAkademik.fromJson(
              Map<String, dynamic>.from(json['konteks'] as Map),
            )
          : const KonteksAkademik(valid: false),
      kelas: kelasRaw is List
          ? kelasRaw
                .whereType<Map>()
                .map((e) => KelasAktif.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      namaHari: json['nama_hari']?.toString(),
      jadwalHariIni: jadwalRaw is List
          ? jadwalRaw
                .whereType<Map>()
                .map((e) => JadwalItem.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
    );
  }
}

/// Item jadwal kanonis (`JadwalResource` backend).
class JadwalItem {
  const JadwalItem({
    required this.hari,
    required this.namaHari,
    this.jamKe,
    this.mulai,
    this.selesai,
    required this.mapelId,
    this.mapelKode,
    required this.mapelNama,
    this.guruId,
    this.guruNama,
    this.kelasId,
  });

  final int hari;
  final String namaHari;
  final int? jamKe;
  final String? mulai; // "07:00"
  final String? selesai;
  final int? mapelId;
  final String? mapelKode;
  final String mapelNama;
  final int? guruId;
  final String? guruNama;
  final int? kelasId;

  factory JadwalItem.fromJson(Map<String, dynamic> json) {
    final mapel = json['mapel'];
    final guru = json['guru'];
    return JadwalItem(
      hari: JsonCast.intOrNull(json['hari']) ?? 0,
      namaHari: (json['nama_hari'] ?? '').toString(),
      jamKe: JsonCast.intOrNull(json['jam_ke']),
      mulai: json['mulai']?.toString(),
      selesai: json['selesai']?.toString(),
      mapelId: (mapel is Map ? JsonCast.intOrNull(mapel['id']) : null),
      mapelKode: mapel is Map ? mapel['kode']?.toString() : null,
      mapelNama: mapel is Map ? (mapel['nama'] ?? '-').toString() : '-',
      guruId: (guru is Map ? JsonCast.intOrNull(guru['id']) : null),
      guruNama: guru is Map ? guru['nama']?.toString() : null,
      kelasId: JsonCast.intOrNull(json['kelas_id']),
    );
  }
}

/// Respons `GET /siswa/jadwal` dan `/siswa/jadwal/hari-ini`.
class JadwalResponse {
  const JadwalResponse({
    this.tanggal,
    this.hari,
    this.namaHari,
    required this.konteks,
    this.jadwal = const [],
  });

  final String? tanggal;
  final int? hari;
  final String? namaHari;
  final KonteksAkademik konteks;
  final List<JadwalItem> jadwal;

  factory JadwalResponse.fromJson(Map<String, dynamic> json) {
    final jadwalRaw = json['jadwal'];
    return JadwalResponse(
      tanggal: json['tanggal']?.toString(),
      hari: JsonCast.intOrNull(json['hari']),
      namaHari: json['nama_hari']?.toString(),
      konteks: json['konteks'] is Map
          ? KonteksAkademik.fromJson(
              Map<String, dynamic>.from(json['konteks'] as Map),
            )
          : const KonteksAkademik(valid: false),
      jadwal: jadwalRaw is List
          ? jadwalRaw
                .whereType<Map>()
                .map((e) => JadwalItem.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
    );
  }
}
