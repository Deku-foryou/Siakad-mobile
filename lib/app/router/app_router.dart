import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/analytics/analytics_service.dart';
import '../../core/notifications/fcm_notification_handler.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/application/auth_state.dart';
import '../../features/auth/presentation/pages/change_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/guru/presentation/absensi/harian/guru_harian_detail_page.dart';
import '../../features/guru/presentation/absensi/harian/guru_harian_edit_page.dart';
import '../../features/guru/presentation/absensi/harian/guru_harian_grid_page.dart';
import '../../features/guru/presentation/absensi/perjam/guru_perjam_detail_page.dart';
import '../../features/guru/presentation/absensi/perjam/guru_perjam_edit_page.dart';
import '../../features/guru/presentation/absensi/perjam/guru_perjam_grid_page.dart';
import '../../features/guru/presentation/guru_shell.dart';
import '../../features/guru/presentation/jadwal/guru_jadwal_detail_page.dart';
import '../../features/guru/presentation/jadwal/guru_jadwal_page.dart';
import '../../features/guru/presentation/kelas/guru_kelas_detail_page.dart';
import '../../features/guru/presentation/kelas/guru_siswa_page.dart';
import '../../features/guru/presentation/notifikasi/guru_notifikasi_detail_page.dart';
import '../../features/guru/presentation/notifikasi/guru_notifikasi_page.dart';
import '../../features/guru/presentation/penilaian/guru_nilai_input_page.dart';
import '../../features/guru/presentation/penilaian/guru_penilaian_detail_page.dart';
import '../../features/siswa/presentation/akademik/siswa_absensi_page.dart';
import '../../features/siswa/presentation/akademik/pengajuan_izin_wali_page.dart';
import '../../features/siswa/presentation/akademik/siswa_kelas_page.dart';
import '../../features/siswa/presentation/akademik/siswa_jadwal_page.dart';
import '../../features/siswa/presentation/akademik/siswa_nilai_page.dart';
import '../../features/siswa/presentation/akademik/siswa_rapor_detail_page.dart';
import '../../features/siswa/presentation/akademik/siswa_rapor_page.dart';
import '../../features/siswa/presentation/keuangan/siswa_attempt_status_page.dart';
import '../../features/siswa/presentation/keuangan/siswa_pembayaran_detail_page.dart';
import '../../features/siswa/presentation/keuangan/siswa_pembayaran_page.dart';
import '../../features/siswa/presentation/keuangan/siswa_tagihan_detail_page.dart';
import '../../features/siswa/presentation/pengumuman/siswa_pengumuman_detail_page.dart';
import '../../features/siswa/presentation/pengumuman/siswa_pengumuman_page.dart';
import '../../features/siswa/presentation/notifikasi/siswa_notifikasi_detail_page.dart';
import '../../features/siswa/presentation/notifikasi/siswa_notifikasi_page.dart';
import '../../features/siswa/presentation/siswa_shell.dart';
import '../../features/wali/presentation/akademik/wali_absensi_page.dart';
import '../../features/wali/presentation/akademik/wali_jadwal_page.dart';
import '../../features/wali/presentation/akademik/wali_nilai_page.dart';
import '../../features/wali/presentation/akademik/wali_rapor_detail_page.dart';
import '../../features/wali/presentation/akademik/wali_rapor_page.dart';
import '../../features/wali/presentation/anak/wali_anak_detail_page.dart';
import '../../features/wali/presentation/keuangan/wali_attempt_status_page.dart';
import '../../features/wali/presentation/keuangan/wali_pembayaran_detail_page.dart';
import '../../features/wali/presentation/keuangan/wali_pembayaran_page.dart';
import '../../features/wali/presentation/keuangan/wali_tagihan_detail_page.dart';
import '../../features/wali/presentation/notifikasi/wali_notifikasi_detail_page.dart';
import '../../features/wali/presentation/wali_shell.dart';
import 'app_routes.dart';
import 'redirect.dart';

/// Menjembatani perubahan AuthState ke GoRouter (refreshListenable).
class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(Ref ref) {
    _subscription = ref.listen<AuthState>(
      authStateProvider,
      (previous, next) => notifyListeners(),
    );
  }

  late final ProviderSubscription<AuthState> _subscription;

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}

/// Global navigator key — digunakan untuk navigasi dari kontekst luar
/// (FCM tap notification → detail notifikasi).
final globalNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Route detail notifikasi per role mobile (lihat AppRoutes).
String? notificationDetailForRole(String? role) {
  switch (role) {
    case 'siswa':
      return AppRoutes.siswaNotifikasiDetail;
    case 'guru':
      return AppRoutes.guruNotifikasiDetail;
    case 'wali':
      return AppRoutes.waliNotifikasiDetail;
    default:
      return null;
  }
}

class _AnalyticsNavigatorObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final name = route.settings.name;
    if (name != null && name.isNotEmpty) {
      AnalyticsService.pageView(screenName: name);
    }
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefreshListenable(ref);
  ref.onDispose(refresh.dispose);

  // Tap FCM → navigasi ke detail notifikasi (role-aware via authStateProvider).
  // Return false bila sesi/router belum siap agar payload bisa dicoba lagi.
  bool fcmOpen(Map<String, Object> payload) {
    final id = FcmNotificationHandler.notificationIdOf(payload);
    if (id == null || id.isEmpty) return false;
    final role = ref.read(authStateProvider).role;
    final path = notificationDetailForRole(role);
    final context = globalNavigatorKey.currentContext;
    if (path == null || context == null || !context.mounted) return false;
    context.go(path.replaceAll(':id', id));
    return true;
  }

  FcmNotificationHandler.onOpen = fcmOpen;
  ref.onDispose(() {
    if (identical(FcmNotificationHandler.onOpen, fcmOpen)) {
      FcmNotificationHandler.onOpen = null;
    }
  });

  return GoRouter(
    navigatorKey: globalNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    observers: [_AnalyticsNavigatorObserver()],
    redirect: (context, state) =>
        resolveRedirect(ref.read(authStateProvider), state.matchedLocation),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        name: 'change-password',
        builder: (context, state) => const ChangePasswordPage(),
      ),
      // Area siswa: shell + sub-route (sub-route memakai root navigator).
      GoRoute(
        path: AppRoutes.siswa,
        name: 'siswa',
        builder: (context, state) => const SiswaShell(),
      ),
      GoRoute(
        path: AppRoutes.siswaJadwal,
        name: 'siswa-jadwal',
        builder: (context, state) => const SiswaJadwalPage(),
      ),
      GoRoute(
        path: AppRoutes.siswaAbsensi,
        name: 'siswa-absensi',
        builder: (context, state) => const SiswaAbsensiPage(),
      ),
      GoRoute(
        path: AppRoutes.siswaKelas,
        name: 'siswa-kelas',
        builder: (context, state) => const SiswaKelasPage(),
      ),
      GoRoute(
        path: AppRoutes.siswaNilai,
        name: 'siswa-nilai',
        builder: (context, state) => const SiswaNilaiPage(),
      ),
      GoRoute(
        path: AppRoutes.siswaRapor,
        name: 'siswa-rapor',
        builder: (context, state) => const SiswaRaporPage(),
      ),
      GoRoute(
        path: AppRoutes.siswaRaporDetailPath,
        name: 'siswa-rapor-detail',
        builder: (context, state) {
          final semesterId = int.tryParse(
            state.pathParameters['semesterId'] ?? '',
          );
          final kelasId = int.tryParse(state.pathParameters['kelasId'] ?? '');
          if (semesterId == null || kelasId == null) {
            return const _InvalidParameterPage();
          }
          return SiswaRaporDetailPage(semesterId: semesterId, kelasId: kelasId);
        },
      ),
      GoRoute(
        path: AppRoutes.siswaPengumuman,
        name: 'siswa-pengumuman',
        builder: (context, state) => const SiswaPengumumanPage(),
      ),
      GoRoute(
        path: AppRoutes.siswaPengumumanDetail,
        name: 'siswa-pengumuman-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return SiswaPengumumanDetailPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.siswaNotifikasi,
        name: 'siswa-notifikasi',
        builder: (context, state) => const SiswaNotifikasiPage(),
      ),
      GoRoute(
        path: AppRoutes.siswaNotifikasiDetail,
        name: 'siswa-notifikasi-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return SiswaNotifikasiDetailPage(id: id);
        },
      ),
      GoRoute(
        path: '/siswa/pembayaran',
        name: 'siswa-pembayaran',
        builder: (context, state) => const SiswaPembayaranPage(),
      ),
      GoRoute(
        path: AppRoutes.siswaTagihanDetail,
        name: 'siswa-tagihan-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return SiswaTagihanDetailPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.siswaPembayaranDetail,
        name: 'siswa-pembayaran-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return SiswaPembayaranDetailPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.siswaAttemptDetail,
        name: 'siswa-attempt-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return SiswaAttemptStatusPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guru,
        name: 'guru',
        builder: (context, state) => const GuruShell(),
      ),
      GoRoute(
        path: AppRoutes.guruKelasDetail,
        name: 'guru-kelas-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruKelasDetailPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guruKelasSiswa,
        name: 'guru-kelas-siswa',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruSiswaPage(kelasId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guruJadwal,
        name: 'guru-jadwal',
        builder: (context, state) => const GuruJadwalPage(),
      ),
      GoRoute(
        path: AppRoutes.guruJadwalDetail,
        name: 'guru-jadwal-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruJadwalDetailPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guruPenugasanDetail,
        name: 'guru-penugasan-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruPenilaianDetailPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guruNilaiInput,
        name: 'guru-nilai-input',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['penugasanId'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruNilaiInputPage(penugasanId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guruPengajuanIzin,
        name: 'guru-pengajuan-izin',
        builder: (context, state) => const PengajuanIzinWaliPage(),
      ),
      GoRoute(
        path: AppRoutes.guruAbsensiHarianGrid,
        name: 'guru-absensi-harian-grid',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['kelasId'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruHarianGridPage(kelasId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guruAbsensiHarianDetail,
        name: 'guru-absensi-harian-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruAbsensiHarianDetailPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guruAbsensiHarianEdit,
        name: 'guru-absensi-harian-edit',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruAbsensiHarianEditPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guruPerjamGrid,
        name: 'guru-perjam-grid',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['pertemuanId'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruPerjamGridPage(pertemuanId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guruPerjamDetail,
        name: 'guru-perjam-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruPerjamDetailPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guruPerjamEdit,
        name: 'guru-perjam-edit',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruPerjamEditPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.guruNotifikasi,
        name: 'guru-notifikasi',
        builder: (context, state) => const GuruNotifikasiPage(),
      ),
      GoRoute(
        path: AppRoutes.guruNotifikasiDetail,
        name: 'guru-notifikasi-detail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const _InvalidParameterPage();
          return GuruNotifikasiDetailPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.wali,
        name: 'wali',
        builder: (context, state) => const WaliShell(),
      ),
      GoRoute(
        path: AppRoutes.waliAnakDetail,
        name: 'wali-anak-detail',
        builder: (context, state) {
          final siswaId = _parseIntParam(state.pathParameters['siswaId']);
          if (siswaId == null) return const _InvalidParameterPage();
          return WaliAnakDetailPage(siswaId: siswaId);
        },
      ),
      GoRoute(
        path: AppRoutes.waliJadwal,
        name: 'wali-jadwal',
        builder: (context, state) {
          final siswaId = _parseIntParam(state.pathParameters['siswaId']);
          if (siswaId == null) return const _InvalidParameterPage();
          return WaliJadwalPage(siswaId: siswaId);
        },
      ),
      GoRoute(
        path: AppRoutes.waliAbsensi,
        name: 'wali-absensi',
        builder: (context, state) {
          final siswaId = _parseIntParam(state.pathParameters['siswaId']);
          if (siswaId == null) return const _InvalidParameterPage();
          return WaliAbsensiPage(siswaId: siswaId);
        },
      ),
      GoRoute(
        path: AppRoutes.waliNilai,
        name: 'wali-nilai',
        builder: (context, state) {
          final siswaId = _parseIntParam(state.pathParameters['siswaId']);
          if (siswaId == null) return const _InvalidParameterPage();
          return WaliNilaiPage(siswaId: siswaId);
        },
      ),
      GoRoute(
        path: AppRoutes.waliRapor,
        name: 'wali-rapor',
        builder: (context, state) {
          final siswaId = _parseIntParam(state.pathParameters['siswaId']);
          if (siswaId == null) return const _InvalidParameterPage();
          return WaliRaporPage(siswaId: siswaId);
        },
      ),
      GoRoute(
        path: AppRoutes.waliRaporDetail,
        name: 'wali-rapor-detail',
        builder: (context, state) {
          final siswaId = _parseIntParam(state.pathParameters['siswaId']);
          final semesterId = _parseIntParam(state.pathParameters['semesterId']);
          final kelasId = _parseIntParam(state.pathParameters['kelasId']);
          if (siswaId == null || semesterId == null || kelasId == null) {
            return const _InvalidParameterPage();
          }
          return WaliRaporDetailPage(
            siswaId: siswaId,
            semesterId: semesterId,
            kelasId: kelasId,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.waliNotifikasiDetail,
        name: 'wali-notifikasi-detail',
        builder: (context, state) {
          final id = _parseIntParam(state.pathParameters['id']);
          if (id == null) return const _InvalidParameterPage();
          return WaliNotifikasiDetailPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.waliPembayaran,
        name: 'wali-pembayaran',
        builder: (context, state) {
          final siswaId = _parseIntParam(state.pathParameters['siswaId']);
          if (siswaId == null) return const _InvalidParameterPage();
          return WaliPembayaranPage(siswaId: siswaId);
        },
      ),
      GoRoute(
        path: AppRoutes.waliTagihanDetail,
        name: 'wali-tagihan-detail',
        builder: (context, state) {
          final siswaId = _parseIntParam(state.pathParameters['siswaId']);
          final id = _parseIntParam(state.pathParameters['id']);
          if (siswaId == null || id == null) {
            return const _InvalidParameterPage();
          }
          return WaliTagihanDetailPage(siswaId: siswaId, id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.waliPembayaranDetail,
        name: 'wali-pembayaran-detail',
        builder: (context, state) {
          final siswaId = _parseIntParam(state.pathParameters['siswaId']);
          final id = _parseIntParam(state.pathParameters['id']);
          if (siswaId == null || id == null) {
            return const _InvalidParameterPage();
          }
          return WaliPembayaranDetailPage(siswaId: siswaId, id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.waliAttemptDetail,
        name: 'wali-attempt-detail',
        builder: (context, state) {
          final siswaId = _parseIntParam(state.pathParameters['siswaId']);
          final id = _parseIntParam(state.pathParameters['id']);
          if (siswaId == null || id == null) {
            return const _InvalidParameterPage();
          }
          return WaliAttemptStatusPage(siswaId: siswaId, id: id);
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Halaman tidak ditemukan: ${state.uri}')),
    ),
  );
});

/// Parse parameter path menjadi int positif; null bila tidak valid.
int? _parseIntParam(String? raw) {
  final value = int.tryParse(raw ?? '');
  return (value != null && value > 0) ? value : null;
}

class _InvalidParameterPage extends StatelessWidget {
  const _InvalidParameterPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Parameter tidak valid')),
      body: const Center(child: Text('Alamat halaman tidak valid.')),
    );
  }
}
