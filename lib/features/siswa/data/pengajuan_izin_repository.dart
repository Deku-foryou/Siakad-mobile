import 'package:dio/dio.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/api_envelope.dart';
import '../../../shared/models/page_meta.dart';
import 'models/pengajuan_izin.dart';

/// Repository Pengajuan Izin/Sakit siswa. Siswa hanya mengakses pengajuan
/// sendiri. Tidak mengubah absensi dari client. `lampiran` opsional (multipart).
class PengajuanIzinRepository {
  PengajuanIzinRepository(this._dio);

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

  /// POST /siswa/pengajuan-izin. Identitas siswa dari token; tidak kirim siswa_id.
  Future<PengajuanIzin> ajukan({
    required String jenis, // sakit | izin
    required String tanggalMulai, // YYYY-MM-DD
    required String tanggalSelesai, // YYYY-MM-DD
    required String keterangan,
    MultipartFile? lampiran,
  }) => _guard(() async {
    final form = FormData.fromMap({
      'jenis': jenis,
      'tanggal_mulai': tanggalMulai,
      'tanggal_selesai': tanggalSelesai,
      'keterangan': keterangan,
      'lampiran': ?lampiran,
    });
    final response = await _dio.post<dynamic>(
      '/siswa/pengajuan-izin',
      data: form,
    );
    final data = ApiEnvelope.dataObject(response);
    final p = data['pengajuan'];
    return PengajuanIzin.fromJson(
      p is Map ? Map<String, dynamic>.from(p) : const {},
    );
  });

  /// GET /siswa/pengajuan-izin (milik sendiri, paginated).
  Future<PagedResult<PengajuanIzin>> daftar({
    String? status,
    int page = 1,
    int perPage = 15,
    CancelToken? cancelToken,
  }) => _guard(() async {
    final params = <String, dynamic>{'page': page, 'per_page': perPage};
    if (status != null && status.isNotEmpty) params['status'] = status;
    final response = await _dio.get<dynamic>(
      '/siswa/pengajuan-izin',
      queryParameters: params,
      cancelToken: cancelToken,
    );
    final data = response.data;
    final list = (data is Map && data['data'] is List)
        ? data['data'] as List
        : const [];
    final metaMap = (data is Map && data['meta'] is Map)
        ? Map<String, dynamic>.from(data['meta'] as Map)
        : null;
    return PagedResult<PengajuanIzin>(
      items: list
          .whereType<Map>()
          .map((e) => PengajuanIzin.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      meta: metaMap == null ? null : PageMeta.fromJson(metaMap),
    );
  });

  /// GET /siswa/pengajuan-izin/{id}
  Future<PengajuanIzin> detail(int id) => _guard(() async {
    final response = await _dio.get<dynamic>('/siswa/pengajuan-izin/$id');
    return PengajuanIzin.fromJson(ApiEnvelope.dataObject(response));
  });

  /// POST /siswa/pengajuan-izin/{id}/batalkan (hanya menunggu).
  Future<PengajuanIzin> batalkan(int id) => _guard(() async {
    final response = await _dio.post<dynamic>(
      '/siswa/pengajuan-izin/$id/batalkan',
    );
    return PengajuanIzin.fromJson(ApiEnvelope.dataObject(response));
  });
}
