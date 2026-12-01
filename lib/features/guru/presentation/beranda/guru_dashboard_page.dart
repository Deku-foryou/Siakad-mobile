import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../application/guru_providers.dart';
import '../../application/guru_tab_index.dart';
import '../../data/models/guru.dart';

/// Beranda guru — data dari `GET /guru/beranda`.
///
/// Fokus pada pekerjaan hari ini: ringkasan mengajar, kelas, jadwal, dan
/// akses cepat. Identitas tidak diulang di banyak kartu.
class GuruDashboardPage extends ConsumerWidget {
  const GuruDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beranda = ref.watch(guruBerandaProvider);
    final unread = ref.watch(guruUnreadCountProvider).value ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda Guru'),
        actions: [
          Badge(
            label: Text(unread > 99 ? '99+' : '$unread'),
            isLabelVisible: unread > 0,
            child: IconButton(
              tooltip: 'Notifikasi',
              onPressed: () => context.push('/guru/notifikasi'),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(guruBerandaProvider);
            ref.invalidate(guruUnreadCountProvider);
            try {
              await Future.wait([
                ref.read(guruBerandaProvider.future),
                ref.read(guruUnreadCountProvider.future),
              ]);
            } catch (_) {
              // Error per-section tampil di masing-masing kartu.
            }
          },
          child: beranda.when(
            loading: () => const AppLoadingState(message: 'Memuat beranda…'),
            error: (error, _) => ListView(
              padding: const EdgeInsets.all(AppSpacing.gutter),
              children: [
                AppErrorRetry(
                  message:
                      'Gagal memuat data.\n${AsyncValueView.errorMessage(error)}',
                  onRetry: () => ref.invalidate(guruBerandaProvider),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
            data: (data) => _DashboardBody(data: data, unreadCount: unread),
          ),
        ),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.data, required this.unreadCount});

  final GuruBeranda data;
  final int unreadCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final r = data.ringkasan;
    final konteks = [
      if (data.konteks.tahunAjaranNama != null) data.konteks.tahunAjaranNama!,
      if (data.konteks.semesterNama != null)
        'Semester ${data.konteks.semesterNama}',
    ].join(' · ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.gutter,
        AppSpacing.lg,
        AppSpacing.gutter,
        AppSpacing.xxl,
      ),
      children: [
        AppGreetingHeader(
          name: data.nama,
          greeting: 'Selamat datang kembali',
          contextLine: konteks.isEmpty
              ? [if (data.nip != null) 'NIP ${data.nip}'].join(' · ')
              : konteks,
          initials: Formatters.initials(data.nama),
          avatarIcon: Icons.co_present_rounded,
          badge: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(
                label: (data.status ?? 'Aktif').toUpperCase(),
                color: StatusBadge.forStatus('hadir'),
              ),
              if (data.kodeGuru != null)
                Text(
                  'Kode ${data.kodeGuru}',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // ------------------------------------------- Ringkasan hari ini
        AppHeroPanel(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ringkasan Hari Ini',
                      style: textTheme.titleSmall?.copyWith(
                        color: scheme.onInverseSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs + 2,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.onInverseSurface.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                      border: Border.all(
                        color: scheme.onInverseSurface.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Text(
                      data.namaHari ?? 'Hari ini',
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onInverseSurface.withValues(alpha: 0.86),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _HeroStat(
                      value: '${r.pertemuanHariIni}',
                      label: 'Pertemuan',
                    ),
                  ),
                  _HeroDivider(),
                  Expanded(
                    child: _HeroStat(
                      value: '${r.absensiHarianHariIni}',
                      label: 'Absensi harian',
                    ),
                  ),
                  _HeroDivider(),
                  Expanded(
                    child: _HeroStat(
                      value: '${r.absensiPerjamHariIni}',
                      label: 'Absensi per jam',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Icon(
                    Icons.notifications_active_outlined,
                    size: 15,
                    color: scheme.onInverseSurface.withValues(alpha: 0.72),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      unreadCount > 0
                          ? '$unreadCount notifikasi belum dibaca'
                          : 'Semua notifikasi sudah dibaca',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onInverseSurface.withValues(alpha: 0.72),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/guru/notifikasi'),
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.onInverseSurface,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Buka'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // ------------------------------------------- Kelas
        SectionHeader(
          title: 'Kelas Anda',
          subtitle: '${data.kelas.length} kelas terhubung',
          action: TextButton(
            onPressed: () => ref.read(guruTabIndexProvider.notifier).set(1),
            child: const Text('Lihat semua'),
          ),
        ),
        if (data.kelas.isEmpty)
          AppCard(
            child: Row(
              children: [
                Icon(Icons.class_outlined, color: scheme.onSurfaceVariant),
                const SizedBox(width: AppSpacing.sm),
                const Expanded(
                  child: Text('Belum ada kelas yang terhubung dengan Anda.'),
                ),
              ],
            ),
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              children: [
                for (var i = 0; i < data.kelas.length; i++) ...[
                  _KelasRow(kelas: data.kelas[i]),
                  if (i != data.kelas.length - 1)
                    Divider(height: 1, color: scheme.outlineVariant),
                ],
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),

        // ------------------------------------------- Jadwal hari ini
        SectionHeader(
          title: 'Jadwal Hari Ini',
          subtitle: data.namaHari,
          action: TextButton(
            onPressed: () => context.push('/guru/jadwal'),
            child: const Text('Lihat semua'),
          ),
        ),
        if (data.jadwalHariIni.isEmpty)
          AppCard(
            child: Text(
              'Tidak ada jadwal mengajar hari ini.',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              children: [
                for (var i = 0; i < data.jadwalHariIni.length; i++) ...[
                  _JadwalRow(item: data.jadwalHariIni[i]),
                  if (i != data.jadwalHariIni.length - 1)
                    Divider(height: 1, color: scheme.outlineVariant),
                ],
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),

        // ------------------------------------------- Akses cepat
        const SectionHeader(title: 'Akses Cepat'),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              Expanded(
                child: _QuickTile(
                  icon: Icons.calendar_month_rounded,
                  label: 'Jadwal',
                  onTap: () => context.push('/guru/jadwal'),
                ),
              ),
              Expanded(
                child: _QuickTile(
                  icon: Icons.class_rounded,
                  label: 'Kelas',
                  onTap: () => ref.read(guruTabIndexProvider.notifier).set(1),
                ),
              ),
              Expanded(
                child: _QuickTile(
                  icon: Icons.fact_check_outlined,
                  label: 'Absensi',
                  onTap: () => ref.read(guruTabIndexProvider.notifier).set(2),
                ),
              ),
              Expanded(
                child: _QuickTile(
                  icon: Icons.grade_rounded,
                  label: 'Nilai',
                  onTap: () => ref.read(guruTabIndexProvider.notifier).set(3),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: textTheme.headlineMedium?.copyWith(
            color: scheme.onInverseSurface,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(
            fontSize: 11.5,
            color: scheme.onInverseSurface.withValues(alpha: 0.66),
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

class _HeroDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 1,
      height: 38,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      color: scheme.onInverseSurface.withValues(alpha: 0.12),
    );
  }
}

class _KelasRow extends StatelessWidget {
  const _KelasRow({required this.kelas});

  final KelasRingkas kelas;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(
              Icons.groups_2_outlined,
              size: 19,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${kelas.nama}${kelas.tingkat != null ? ' · Tingkat ${kelas.tingkat}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (kelas.jumlahSiswa != null) '${kelas.jumlahSiswa} siswa',
                    if (kelas.mapel.isNotEmpty)
                      kelas.mapel.map((m) => m.nama).join(', '),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: scheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _JadwalRow extends StatelessWidget {
  const _JadwalRow({required this.item});

  final JadwalGuruItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Text(
              item.jamKe != null ? '${item.jamKe}' : '—',
              style: textTheme.labelLarge?.copyWith(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.mapel.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (item.mulai != null)
                      '${item.mulai}${item.selesai != null ? '–${item.selesai}' : ''}',
                    'Kelas ${item.kelas.nama}',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Column(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Icon(icon, size: 19, color: scheme.onPrimaryContainer),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
