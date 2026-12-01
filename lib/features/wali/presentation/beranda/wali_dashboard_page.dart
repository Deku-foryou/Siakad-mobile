import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../application/wali_providers.dart';
import '../../application/wali_tab_index.dart';
import '../../data/models/wali.dart';

/// Beranda wali — `GET /api/v1/wali/beranda`.
///
/// Prioritas informasi: identitas wali, anak terpilih, ringkasan relasi,
/// keuangan anak, lalu daftar anak terhubung.
class WaliDashboardPage extends ConsumerWidget {
  const WaliDashboardPage({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(waliBerandaProvider);
    ref.invalidate(waliUnreadCountProvider);
    ref.invalidate(waliAnakListProvider);
    try {
      await Future.wait([
        ref.read(waliBerandaProvider.future),
        ref.read(waliUnreadCountProvider.future),
        ref.read(waliAnakListProvider.future),
      ]);
    } catch (_) {
      // Error per-section ditampilkan di masing-masing kartu.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beranda = ref.watch(waliBerandaProvider);
    final unread = ref.watch(waliUnreadCountProvider);

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Beranda Wali'),
          actions: [
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: () => ref.read(waliTabIndexProvider.notifier).set(3),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
        body: SafeArea(
          child: beranda.when(
            loading: () => const AppLoadingState(message: 'Memuat beranda…'),
            error: (error, _) => ListView(
              padding: const EdgeInsets.all(AppSpacing.gutter),
              children: [
                AppErrorRetry(
                  message:
                      'Gagal memuat data.\n${AsyncValueView.errorMessage(error)}',
                  onRetry: () => ref.invalidate(waliBerandaProvider),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
            data: (data) => _DashboardBody(
              data: data,
              unreadCount: unread.value ?? data.ringkasan.notifikasiBelumDibaca,
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.data, required this.unreadCount});

  final BerandaWali data;
  final int unreadCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final selectedId = ref.watch(waliAnakAktifProvider);
    final anakTerpilih = data.anak.where((a) => a.id == selectedId).firstOrNull;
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
          name: data.name.isEmpty ? 'Wali Murid' : data.name,
          greeting: 'Selamat datang kembali',
          contextLine: konteks.isEmpty
              ? '@${data.akunUsername}'
              : '$konteks · @${data.akunUsername}',
          avatarIcon: Icons.family_restroom_rounded,
          badge: StatusBadge(
            label: '${data.anak.length} anak terhubung',
            color: AppColors.primary,
          ),
        ),

        if (data.konteks.peringatan.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ...data.konteks.peringatan.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: AppBanner(message: p, tone: BannerTone.warning),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),

        // ------------------------------------------------ Anak terpilih
        if (anakTerpilih != null) ...[
          AppCard(
            color: scheme.primaryContainer,
            borderColor: scheme.primary.withValues(alpha: 0.14),
            onTap: () => context.push('/wali/anak/${anakTerpilih.id}'),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: Text(
                    Formatters.initials(anakTerpilih.nama),
                    style: textTheme.titleSmall?.copyWith(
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
                        'Anak terpilih',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.onPrimaryContainer.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                      Text(
                        anakTerpilih.nama ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        [
                          if (anakTerpilih.kelas != null) anakTerpilih.kelas!,
                          if (anakTerpilih.nis != null)
                            'NIS ${anakTerpilih.nis}',
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onPrimaryContainer.withValues(
                            alpha: 0.75,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onPrimaryContainer,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],

        // ------------------------------------------------ Ringkasan relasi
        const SectionHeader(
          title: 'Ringkasan Relasi',
          subtitle: 'Status verifikasi seluruh anak',
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Terverifikasi',
                  value: '${data.ringkasan.jumlahAnak}',
                  color: AppColors.success,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Menunggu',
                  value: '${data.ringkasan.jumlahMenunggu}',
                  color: AppColors.warning,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Ditolak',
                  value: '${data.ringkasan.jumlahDitolak}',
                  color: AppColors.error,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Berakhir',
                  value: '${data.ringkasan.jumlahBerakhir}',
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // ------------------------------------------------ Notifikasi
        AppCard(
          onTap: () => ref.read(waliTabIndexProvider.notifier).set(3),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Badge(
                  isLabelVisible: unreadCount > 0,
                  label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
                  child: Icon(
                    Icons.notifications_rounded,
                    size: 19,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Notifikasi', style: textTheme.titleSmall),
                    Text(
                      unreadCount > 0
                          ? '$unreadCount belum dibaca'
                          : 'Semua notifikasi sudah dibaca',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // ------------------------------------------------ Keuangan anak
        if (selectedId != null)
          _KeuanganCard(siswaId: selectedId)
        else
          AppCard(
            child: Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Ringkasan keuangan tersedia setelah ada anak '
                    'terverifikasi dan dipilih.',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),

        // ------------------------------------------------ Anak terhubung
        SectionHeader(
          title: 'Anak Terhubung',
          subtitle: '${data.anak.length} anak dengan relasi terverifikasi',
          action: TextButton(
            onPressed: () => ref.read(waliTabIndexProvider.notifier).set(1),
            child: const Text('Lihat semua'),
          ),
        ),
        if (data.anak.isEmpty)
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Icon(
                  Icons.family_restroom_rounded,
                  size: 36,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Belum ada anak dengan relasi terverifikasi.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Gunakan tab Anak untuk melihat status seluruh relasi '
                  '(termasuk yang menunggu verifikasi / ditolak / berakhir).',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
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
                for (var i = 0; i < data.anak.length; i++) ...[
                  _AnakRow(
                    anak: data.anak[i],
                    selected: data.anak[i].id == selectedId,
                    onTap: () {
                      ref
                          .read(selectedAnakIdProvider.notifier)
                          .set(data.anak[i].id);
                      context.push('/wali/anak/${data.anak[i].id}');
                    },
                  ),
                  if (i != data.anak.length - 1)
                    Divider(height: 1, color: scheme.outlineVariant),
                ],
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),

        // ------------------------------------------------ Akses cepat
        const SectionHeader(title: 'Akses Cepat'),
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            children: [
              AppActionRow(
                icon: Icons.calendar_month_rounded,
                title: 'Jadwal',
                subtitle: 'Jadwal pelajaran anak',
                enabled: selectedId != null,
                onTap: () => context.push('/wali/anak/$selectedId/jadwal'),
              ),
              AppActionRow(
                icon: Icons.fact_check_outlined,
                title: 'Absensi',
                subtitle: 'Kehadiran harian & per jam',
                enabled: selectedId != null,
                onTap: () => context.push('/wali/anak/$selectedId/absensi'),
              ),
              AppActionRow(
                icon: Icons.grade_rounded,
                title: 'Nilai',
                subtitle: 'Nilai akhir anak',
                enabled: selectedId != null,
                onTap: () => context.push('/wali/anak/$selectedId/nilai'),
              ),
              AppActionRow(
                icon: Icons.description_rounded,
                title: 'Rapor',
                subtitle: 'Rapor final anak',
                enabled: selectedId != null,
                onTap: () => context.push('/wali/anak/$selectedId/rapor'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          value,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: color ?? scheme.onSurface,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            fontSize: 10.5,
            color: scheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _AnakRow extends StatelessWidget {
  const _AnakRow({
    required this.anak,
    required this.onTap,
    this.selected = false,
  });

  final AnakRingkas anak;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: scheme.primaryContainer,
              child: Text(
                Formatters.initials(anak.nama),
                style: textTheme.labelMedium?.copyWith(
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
                    anak.nama ?? '-',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (anak.nis != null) 'NIS ${anak.nis}',
                      if (anak.kelas != null) anak.kelas!,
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
            if (selected) StatusBadge(label: 'Dipilih', color: scheme.primary),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _KeuanganCard extends ConsumerWidget {
  const _KeuanganCard({required this.siswaId});

  final int siswaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ringkasan = ref.watch(anakRingkasanKeuanganProvider(siswaId));
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: ringkasan.when(
        loading: () => const Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(child: Text('Memuat ringkasan keuangan…')),
          ],
        ),
        error: (error, _) => Row(
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.sm),
            const Expanded(child: Text('Ringkasan keuangan tidak tersedia.')),
            TextButton(
              onPressed: () =>
                  ref.invalidate(anakRingkasanKeuanganProvider(siswaId)),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
        data: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_rounded,
                    size: 18,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Keuangan Anak',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(waliTabIndexProvider.notifier).set(2),
                  child: const Text('Detail'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              Formatters.rupiah(data.sisaKewajiban),
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              'Sisa kewajiban · saldo ${Formatters.rupiah(data.saldo)}',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
