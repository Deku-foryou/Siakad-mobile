import 'package:dio/dio.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/api_envelope.dart';
import '../../../shared/models/page_meta.dart';
import 'models/pengajuan_izin.dart';

/// Repository PERSETUJUAN pengajuan izin/sakit untuk WALI KELAS.
/// Backend memverifikasi `kelas.guru_idguru`; UI bukan pengganti keamanan.
/// Hanya menunggu→disetujui|ditolak. Tidak mengubah absensi dari client.
class PengajuanIzinWaliRepository {
  PengajuanIzinWaliRepository(this._dio);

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

  Future<PagedResult<PengajuanIzin>> daftar({
    String? status,
    String? dari,
    String? sampai,
    int page = 1,
    int perPage = 15,
    CancelToken? cancelToken,
  }) => _guard(() async {
    final params = <String, dynamic>{'page': page, 'per_page': perPage};
    if (status != null && status.isNotEmpty) params['status'] = status;
    if (dari != null && dari.isNotEmpty) params['dari'] = dari;
    if (sampai != null && sampai.isNotEmpty) params['sampai'] = sampai;
    final response = await _dio.get<dynamic>(
      '/wali-kelas/pengajuan-izin',
      queryParameters: params,
    );
    final body = response.data;
    final list = (body is Map && body['data'] is List)
        ? body['data'] as List
        : const [];
    final metaMap = (body is Map && body['meta'] is Map)
        ? Map<String, dynamic>.from(body['meta'] as Map)
        : null;
    return PagedResult<PengajuanIzin>(
      items: list
          .whereType<Map>()
          .map((e) => PengajuanIzin.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      meta: metaMap == null ? null : PageMeta.fromJson(metaMap),
    );
  });

  Future<PengajuanIzin> detail(int id) => _guard(() async {
    final response = await _dio.get<dynamic>('/wali-kelas/pengajuan-izin/$id');
    return PengajuanIzin.fromJson(ApiEnvelope.dataObject(response));
  });

  Future<PengajuanIzin> setujui(int id, {String? catatan}) => _guard(() async {
    final response = await _dio.post<dynamic>(
      '/wali-kelas/pengajuan-izin/$id/setujui',
      data: {
        if (catatan != null && catatan.trim().isNotEmpty)
          'catatan': catatan.trim(),
      },
    );
    return PengajuanIzin.fromJson(ApiEnvelope.dataObject(response));
  });

  Future<PengajuanIzin> tolak(int id, String alasan) => _guard(() async {
    final response = await _dio.post<dynamic>(
      '/wali-kelas/pengajuan-izin/$id/tolak',
      data: {'alasan': alasan.trim()},
    );
    return PengajuanIzin.fromJson(ApiEnvelope.dataObject(response));
  });
}
