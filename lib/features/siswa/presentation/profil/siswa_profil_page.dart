import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../auth/application/auth_state.dart';
import '../../application/siswa_providers.dart';
import '../../data/models/beranda.dart';

/// Profil siswa — read-only dari `GET /siswa/profil` + informasi sesi lokal.
///
/// Seluruh data dinamis dari API (selaras halaman Profil Saya Laravel):
/// identitas & informasi pribadi, data akademik & sekolah, kontak,
/// orang tua/wali, informasi akun, dan sesi perangkat.
/// Tidak ada password/token/credential yang ditampilkan.
/// Menangani loading, error, data kosong, dan pull-to-refresh.
/// Layout responsif berdasarkan lebar tersedia (`LayoutBuilder`).
class SiswaProfilPage extends ConsumerWidget {
  const SiswaProfilPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilProvider);
    final auth = ref.watch(authStateProvider);

    void retry() => ref.invalidate(profilProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => retry(),
          child: profil.when(
            loading: () => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(
                  height: 240,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            ),
            error: (error, _) => ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                AsyncValueView<void>(
                  value: AsyncValue.error(error, StackTrace.current),
                  onRetry: retry,
                  data: (_) => const SizedBox.shrink(),
                ),
              ],
            ),
            data: (data) => _ProfilContent(data: data, auth: auth),
          ),
        ),
      ),
    );
  }
}

class _ProfilContent extends ConsumerWidget {
  const _ProfilContent({required this.data, required this.auth});

  final ProfilSiswa data;
  final AuthState auth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final konteks = data.konteks;

    final kelasLabel = data.kelas.isEmpty
        ? 'Belum ditempatkan di kelas aktif'
        : data.kelas
              .map(
                (k) => k.tingkat != null && k.tingkat!.trim().isNotEmpty
                    ? '${k.nama} (T${k.tingkat})'
                    : k.nama,
              )
              .join(', ');

    // --- Aturan penyajian identitas (tidak mengubah data backend) ---
    // NIS ditampilkan sekali di bagian identitas.
    final nis = data.nis.trim();
    // NISN hanya ditampilkan terpisah bila nilainya berbeda dari NIS.
    final nisn = (data.nisn ?? '').trim();
    final tampilkanNisn = nisn.isNotEmpty && nisn != nis;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            // ------------------------------------------- Header
            InfoCard(
              child: Column(
                children: [
                  _Avatar(data: data),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _tampilkan(data.nama),
                    textAlign: TextAlign.center,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // Username tetap informasi akun (label Username di bawah);
                  // bukan NIS. Baris NIS/NISN di hapus dari ringkasan atas.
                  Text(
                    '@${_tampilkan(data.akunUsername)}',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      StatusBadge(
                        label: _statusLabel(data.status),
                        color: _statusColor(data.status),
                      ),
                      StatusBadge(
                        label: _roleLabel(auth.user?.level),
                        color: AppColors.info,
                      ),
                    ],
                  ),
                  if (konteks.valid &&
                      (konteks.tahunAjaranNama != null ||
                          konteks.semesterNama != null)) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      Formatters.listJoin([
                        if (konteks.tahunAjaranNama != null)
                          'Tahun Ajaran ${konteks.tahunAjaranNama}',
                        if (konteks.semesterNama != null)
                          'Semester ${konteks.semesterNama}',
                      ]),
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // ---------------------- Identitas & informasi pribadi
            const SectionHeader(title: 'Identitas & Informasi Pribadi'),
            _ProfilFieldGrid([
              _ProfilField(
                label: 'NIS',
                value: _tampilkan(data.nis),
                empty: nis.isEmpty,
              ),
              if (tampilkanNisn)
                _ProfilField(label: 'NISN', value: nisn, empty: false),
              _ProfilField(
                label: 'NIK',
                value: data.nik ?? _kosong,
                empty: data.nik == null,
              ),
              _ProfilField(
                label: 'Tempat Lahir',
                value: data.tempatLahir ?? _kosong,
                empty: data.tempatLahir == null,
              ),
              _ProfilField(
                label: 'Tanggal Lahir',
                value: data.tanggalLahir == null
                    ? _kosong
                    : Formatters.tanggalDmY(data.tanggalLahir),
                empty: data.tanggalLahir == null,
              ),
              _ProfilField(
                label: 'Jenis Kelamin',
                value: _jenisKelaminLabel(data.jenisKelamin),
                empty: data.jenisKelamin == null,
              ),
              _ProfilField(
                label: 'Agama',
                value: data.agama ?? _kosong,
                empty: data.agama == null,
              ),
              _ProfilField(
                label: 'Tahun Masuk',
                value: data.tahunMasuk?.toString() ?? _kosong,
                empty: data.tahunMasuk == null,
              ),
              _ProfilField(
                label: 'Asal Sekolah',
                value: data.asalSekolah ?? _kosong,
                empty: data.asalSekolah == null,
              ),
            ]),
            const SizedBox(height: AppSpacing.md),

            // ---------------------- Data akademik & sekolah
            const SectionHeader(title: 'Data Akademik & Sekolah'),
            if (!konteks.valid)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: AppBanner(
                  tone: BannerTone.warning,
                  message:
                      'Konteks akademik belum valid. Belum ada tahun '
                      'ajaran/semester aktif atau semester tidak cocok '
                      'dengan tahun ajaran. Informasi akademik belum '
                      'dapat ditampilkan sampai konteks diperbaiki.',
                ),
              ),
            _ProfilFieldGrid([
              _ProfilField(
                label: 'Tahun Ajaran',
                value: konteks.tahunAjaranNama ?? _kosong,
                empty: konteks.tahunAjaranNama == null,
              ),
              _ProfilField(
                label: 'Semester',
                value: konteks.semesterNama ?? _kosong,
                empty: konteks.semesterNama == null,
              ),
              _ProfilField(
                label: 'Kelas',
                value: kelasLabel,
                empty: data.kelas.isEmpty,
                fullWidth: true,
              ),
              _ProfilField(
                label: 'Jurusan',
                value: data.jurusanList.isEmpty
                    ? _kosong
                    : data.jurusanList.join(', '),
                empty: data.jurusanList.isEmpty,
              ),
              _ProfilField(
                label: 'Wali Kelas',
                value: data.waliKelasList.isEmpty
                    ? 'Belum ditentukan'
                    : data.waliKelasList.join(', '),
                empty: data.waliKelasList.isEmpty,
                fullWidth: true,
              ),
            ]),
            const SizedBox(height: AppSpacing.md),

            // ---------------------- Kontak siswa
            const SectionHeader(title: 'Kontak'),
            _ProfilFieldGrid([
              _ProfilField(
                label: 'Alamat',
                value: data.alamat ?? _kosong,
                empty: data.alamat == null,
                fullWidth: true,
              ),
              _ProfilField(
                label: 'Telepon Siswa',
                value: data.teleponSiswa ?? _kosong,
                empty: data.teleponSiswa == null,
                onTap: _telCallback(data.teleponSiswa),
                fullWidth: true,
              ),
              _ProfilField(
                label: 'Email Siswa',
                value: data.email ?? _kosong,
                empty: data.email == null,
                fullWidth: true,
              ),
            ]),
            const SizedBox(height: AppSpacing.md),

            // ---------------------- Orang tua / wali
            const SectionHeader(title: 'Informasi Orang Tua / Wali'),
            if (!data.punyaKontakOrangTua)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: const AppBanner(
                  tone: BannerTone.warning,
                  message:
                      'Kontak orang tua/wali belum tersedia. '
                      'Hubungi admin sekolah untuk melengkapinya.',
                ),
              ),
            _ProfilFieldGrid([
              _ProfilField(
                label: 'Ayah',
                value: data.namaAyah ?? _kosong,
                subValue: _teleponSub(data.teleponAyah),
                empty: data.namaAyah == null,
                onTap: _telCallback(data.teleponAyah),
              ),
              _ProfilField(
                label: 'Ibu',
                value: data.namaIbu ?? _kosong,
                subValue: _teleponSub(data.teleponIbu),
                empty: data.namaIbu == null,
                onTap: _telCallback(data.teleponIbu),
              ),
              _ProfilField(
                label: 'Wali Murid',
                value: data.namaWali ?? _kosong,
                subValue: _teleponSub(data.teleponWali),
                empty: data.namaWali == null,
                onTap: _telCallback(data.teleponWali),
                fullWidth: true,
              ),
              _ProfilField(
                label: 'Telepon Orang Tua/Wali',
                value: data.teleponOrtu ?? _kosong,
                empty: data.teleponOrtu == null,
                onTap: _telCallback(data.teleponOrtu),
                fullWidth: true,
              ),
            ]),
            const SizedBox(height: AppSpacing.md),

            // ---------------------- Informasi akun
            const SectionHeader(title: 'Informasi Akun'),
            _ProfilFieldGrid([
              _ProfilField(
                label: 'Username',
                value: _tampilkan(data.akunUsername),
                empty: data.akunUsername.trim().isEmpty,
              ),
              _ProfilField(label: 'Role', value: _roleLabel(auth.user?.level)),
              _ProfilField(
                label: 'Status Password',
                value: data.akunWajibGantiPassword
                    ? 'Belum diganti'
                    : 'Sudah diganti',
                accent: data.akunWajibGantiPassword ? AppColors.warning : null,
              ),
            ]),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => context.push(AppRoutes.changePassword),
                icon: const Icon(Icons.lock_rounded),
                label: const Text('Pengaturan Akun'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // ---------------------- Sesi perangkat
            const SectionHeader(title: 'Sesi Perangkat'),
            _SesiCard(auth: auth),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: auth.isSubmitting
                  ? null
                  : () => _confirmLogout(context, ref, allDevices: false),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Logout Perangkat Ini'),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton.icon(
              onPressed: auth.isSubmitting
                  ? null
                  : () => _confirmLogout(context, ref, allDevices: true),
              icon: const Icon(Icons.devices_other_rounded),
              label: const Text('Logout Semua Perangkat'),
            ),
            const SizedBox(height: AppSpacing.sm),

            // ---------------------- Catatan read-only
            const AppBanner(
              message:
                  'Halaman ini bersifat baca saja. Jika ada data yang '
                  'belum benar atau belum terisi, silakan hubungi admin '
                  'sekolah untuk pengajuan perubahan.',
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(
    BuildContext context,
    WidgetRef ref, {
    required bool allDevices,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(allDevices ? 'Logout Semua Perangkat' : 'Logout'),
        content: Text(
          allDevices
              ? 'Keluar dari SEMUA perangkat yang memakai akun ini? '
                    'Anda perlu login kembali di semua perangkat.'
              : 'Keluar dari akun pada perangkat ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final controller = ref.read(authStateProvider.notifier);
    if (allDevices) {
      await controller.logoutAll();
    } else {
      await controller.logout();
    }
  }
}

// ---------------------------------------------------------------- Helpers

const String _kosong = 'Belum diisi';

String _tampilkan(String? value) =>
    (value == null || value.trim().isEmpty) ? _kosong : value.trim();

String _jenisKelaminLabel(String? value) {
  switch ((value ?? '').toUpperCase()) {
    case 'L':
      return 'Laki-laki';
    case 'P':
      return 'Perempuan';
    default:
      return _kosong;
  }
}

/// Status siswa sesuai mapping Laravel (`aktif/lulus/pindah/keluar`).
String _statusLabel(String? status) {
  switch ((status ?? '').toLowerCase()) {
    case 'aktif':
      return 'Aktif';
    case 'lulus':
      return 'Lulus';
    case 'pindah':
      return 'Pindah';
    case 'keluar':
      return 'Keluar';
    default:
      return _tampilkan(status);
  }
}

Color _statusColor(String? status) {
  switch ((status ?? '').toLowerCase()) {
    case 'aktif':
      return AppColors.success;
    case 'lulus':
      return AppColors.info;
    case 'pindah':
      return AppColors.textMuted;
    default:
      return AppColors.error;
  }
}

/// Role badge. `/siswa/profil` hanya untuk role siswa; fallback `Siswa`.
String _roleLabel(String? level) {
  switch ((level ?? '').toLowerCase()) {
    case 'siswa':
      return 'Siswa';
    case 'guru':
      return 'Guru';
    case 'wali':
      return 'Wali';
    default:
      return 'Siswa';
  }
}

String _teleponSub(String? telepon) =>
    (telepon == null || telepon.trim().isEmpty) ? _kosong : telepon.trim();

VoidCallback? _telCallback(String? telepon) {
  final digits = (telepon ?? '').replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.isEmpty) return null;
  return () async {
    final uri = Uri(scheme: 'tel', path: digits);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  };
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.data});

  final ProfilSiswa data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fallback = CircleAvatar(
      radius: 36,
      backgroundColor: scheme.primaryContainer,
      child: Text(
        Formatters.initials(data.nama),
        style: textTheme.titleLarge?.copyWith(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    final fotoUrl = data.fotoUrl;
    if (fotoUrl == null || fotoUrl.trim().isEmpty) return fallback;

    return ClipOval(
      child: SizedBox(
        width: 72,
        height: 72,
        child: Image.network(
          fotoUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return fallback;
          },
          errorBuilder: (context, error, stackTrace) => fallback,
        ),
      ),
    );
  }
}

/// Kartu field profil (label + nilai), konsisten dengan `AppCard`.
class _ProfilField extends StatelessWidget {
  const _ProfilField({
    required this.label,
    required this.value,
    this.subValue,
    this.empty = false,
    this.onTap,
    this.accent,
    this.fullWidth = false,
  });

  final String label;
  final String value;
  final String? subValue;
  final bool empty;
  final VoidCallback? onTap;
  final Color? accent;

  /// Bila true, kartu mengambil lebar penuh (field panjang/kontak).
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final color = empty
        ? scheme.onSurfaceVariant
        : (accent ?? scheme.onSurface);

    final content = Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs + 2),
          Text(
            value,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
              height: 1.3,
            ),
          ),
          if (subValue != null) ...[
            const SizedBox(height: 2),
            Text(
              subValue!,
              style: textTheme.bodySmall?.copyWith(
                color: subValue == _kosong
                    ? scheme.onSurfaceVariant
                    : (onTap != null
                          ? scheme.primary
                          : scheme.onSurfaceVariant),
              ),
            ),
          ],
        ],
      ),
    );

    return AppCard(
      padding: EdgeInsets.zero,
      radius: AppSpacing.radiusMd,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: content,
            ),
    );
  }
}

/// Grid responsif berdasarkan **lebar tersedia** (bukan jenis perangkat):
/// - lebar >= [AppSpacing.compactWidth]: grid 2 kolom untuk field pendek;
///   field `fullWidth` mengambil lebar penuh (satu baris);
/// - lebar sempit: satu kolom, tidak ada overflow.
class _ProfilFieldGrid extends StatelessWidget {
  const _ProfilFieldGrid(this.fields);

  final List<_ProfilField> fields;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = AppSpacing.xs;
        final maxWidth = constraints.maxWidth;
        final twoColumns = maxWidth >= AppSpacing.compactWidth;

        if (!twoColumns) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < fields.length; i++) ...[
                if (i != 0) const SizedBox(height: spacing),
                fields[i],
              ],
            ],
          );
        }

        final halfWidth = (maxWidth - spacing) / 2;

        // Rakit baris; field fullWidth memecah baris & ambil lebar penuh.
        final children = <Widget>[];
        final buffer = <_ProfilField>[];

        void flushBuffer() {
          if (buffer.isEmpty) return;
          for (var i = 0; i < buffer.length; i += 2) {
            final first = buffer[i];
            final second = (i + 1 < buffer.length) ? buffer[i + 1] : null;
            children.add(
              Padding(
                padding: const EdgeInsets.only(bottom: spacing),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: first),
                      const SizedBox(width: spacing),
                      if (second != null)
                        Expanded(child: second)
                      else
                        SizedBox(width: halfWidth),
                    ],
                  ),
                ),
              ),
            );
          }
          buffer.clear();
        }

        for (final field in fields) {
          if (field.fullWidth) {
            flushBuffer();
            children.add(
              Padding(
                padding: const EdgeInsets.only(bottom: spacing),
                child: SizedBox(width: maxWidth, child: field),
              ),
            );
          } else {
            buffer.add(field);
          }
        }
        flushBuffer();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );
      },
    );
  }
}

class _SesiCard extends StatelessWidget {
  const _SesiCard({required this.auth});

  final AuthState auth;

  String _formatDate(DateTime value) =>
      Formatters.tanggalDmY(value.toLocal().toIso8601String());

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        children: [
          InfoRow(
            label: 'Status',
            value: auth.isAuthenticated ? 'Sesi aktif' : 'Tidak aktif',
          ),
          if (auth.deviceName != null && auth.deviceName!.isNotEmpty)
            InfoRow(label: 'Perangkat', value: auth.deviceName!),
          if (auth.tokenExpiresAt != null)
            InfoRow(
              label: 'Token berlaku hingga',
              value: _formatDate(auth.tokenExpiresAt!),
            ),
        ],
      ),
    );
  }
}
