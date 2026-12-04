import 'package:dio/dio.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/api_envelope.dart';
import '../../../shared/models/page_meta.dart';
import 'models/kelas.dart';

/// Repository Kelas siswa — read-only.
///
/// Memakai Dio terpusat + normalisasi [ApiException]. Identitas siswa selalu
/// dari token backend; repository TIDAK mengirim siswa_id. Kelas id dikirim
/// hanya untuk memilih rombel milik siswa; backend memverifikasi keanggotaan
/// (anti-IDOR). Tidak ada data pribadi sensitif dikembalikan.
class KelasRepository {
  KelasRepository(this._dio);

  final Dio _dio;

  Future<T> _guard<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ErrorMapper.map(e);
    }
  }

  Map<String, dynamic> _params(Map<String, Object?> raw) {
    final params = <String, dynamic>{};
    raw.forEach((key, value) {
      if (value != null && value != '') params[key] = value;
    });
    return params;
  }

  /// `GET /siswa/kelas` — rombel aktif siswa pada konteks akademik aktif.
  Future<KelasAktifResult> kelasAktif() => _guard(() async {
    final response = await _dio.get<dynamic>('/siswa/kelas');
    return KelasAktifResult.fromJson(ApiEnvelope.dataObject(response));
  });

  /// `GET /siswa/kelas/{kelas}` — info kelas (hanya rombel milik siswa).
  Future<KelasInfo> kelas(int kelasId) => _guard(() async {
    final response = await _dio.get<dynamic>('/siswa/kelas/$kelasId');
    final data = ApiEnvelope.dataObject(response);
    final kelas = data['kelas'];
    if (kelas is Map) {
      return KelasInfo.fromJson(Map<String, dynamic>.from(kelas));
    }
    throw const ApiException(
      kind: ApiErrorKind.invalidResponse,
      message: 'Format data kelas tidak valid.',
    );
  });

  /// `GET /siswa/kelas/{kelas}/siswa` — teman sekelas (paginated, nama/foto).
  Future<PagedResult<KelasAnggota>> temanSekelas(
    int kelasId, {
    String? q,
    int page = 1,
    int perPage = 15,
    CancelToken? cancelToken,
  }) => _guard(() async {
    final response = await _dio.get<dynamic>(
      '/siswa/kelas/$kelasId/siswa',
      queryParameters: _params({'q': q, 'page': page, 'per_page': perPage}),
      cancelToken: cancelToken,
    );
    final data = ApiEnvelope.dataObject(response);
    final items = data['items'];
    final meta = ApiEnvelope.meta(response);
    return PagedResult<KelasAnggota>(
      items: items is List
          ? items
                .whereType<Map>()
                .map((e) => KelasAnggota.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const [],
      meta: meta == null ? null : PageMeta.fromJson(meta),
    );
  });

  /// `GET /siswa/kelas/{kelas}/absensi` — agregat kelas untuk tanggal/rentang.
  Future<KelasAbsensi> absensiKelas(
    int kelasId, {
    String? tanggal,
    String? dari,
    String? sampai,
  }) => _guard(() async {
    final response = await _dio.get<dynamic>(
      '/siswa/kelas/$kelasId/absensi',
      queryParameters: _params({
        'tanggal': tanggal,
        'dari': dari,
        'sampai': sampai,
      }),
    );
    final data = ApiEnvelope.dataObject(response);
    final ringkasan = data['ringkasan'];
    if (ringkasan is Map) {
      return KelasAbsensi.fromJson(Map<String, dynamic>.from(ringkasan));
    }
    return const KelasAbsensi();
  });

  /// `GET /siswa/kelas/{kelas}/absensi/riwayat` — agregat per tanggal.
  Future<List<KelasAbsensiHari>> absensiRiwayat(
    int kelasId, {
    String? dari,
    String? sampai,
  }) => _guard(() async {
    final response = await _dio.get<dynamic>(
      '/siswa/kelas/$kelasId/absensi/riwayat',
      queryParameters: _params({'dari': dari, 'sampai': sampai}),
    );
    final data = ApiEnvelope.dataObject(response);
    final list = data['riwayat'];
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((e) => KelasAbsensiHari.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  });
}
