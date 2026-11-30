import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../application/siswa_providers.dart';
import '../../application/siswa_tab_index.dart';
import '../../data/models/beranda.dart';
import '../../data/models/keuangan.dart';

/// Beranda siswa — data dari `GET /siswa/beranda` (+ringkasan keuangan &
/// pengumuman terbaru dari endpoint masing-masing).
class SiswaDashboardPage extends ConsumerWidget {
  const SiswaDashboardPage({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(berandaProvider);
    ref.invalidate(unreadCountProvider);
    ref.invalidate(ringkasanProvider);
    // Tunggu futures yang dibatalkan/berubah; error dibiarkan ke UI per-kartu.
    try {
      await Future.wait([
        ref.read(berandaProvider.future),
        ref.read(unreadCountProvider.future),
        ref.read(ringkasanProvider.future),
      ]);
    } catch (_) {
      // Error per-section ditampilkan di masing-masing kartu.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final beranda = ref.watch(berandaProvider);
    final ringkasan = ref.watch(ringkasanProvider);

    return RefreshIndicator(
      onRefresh: () => _refresh(ref),
      child: Scaffold(
        body: SafeArea(
          child: beranda.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => AsyncValueView<void>(
              value: AsyncValue.error(error, StackTrace.current),
              onRetry: () => ref.invalidate(berandaProvider),
              data: (_) => const SizedBox.shrink(),
            ),
            data: (data) =>
                _DashboardBody(data: data, ringkasanValue: ringkasan),
          ),
        ),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.data, required this.ringkasanValue});

  final BerandaSiswa data;
  final AsyncValue<RingkasanKeuangan> ringkasanValue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final siswa = data;

    return ListView(
      // Padding bawah ekstra agar konten terakhir tidak menempel/tertutup
      // bottom navigation saat di-scroll sampai ujung.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      children: [
        // ------------------------------------------------ Hero (emerald)
        _HeroCard(siswa: siswa),
        const SizedBox(height: AppSpacing.md),

        // ------------------------------------------------ Konteks TA/semester (di hero)
        // Peringatan konteks (jika ada dari backend)
        ...siswa.konteks.peringatan.map(
          (p) => Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: InfoCard(
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: scheme.tertiary),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(p)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // ------------------------------------------------ Fitur Utama (grid)
        const SectionHeader(title: 'Fitur Utama'),
        const SizedBox(height: AppSpacing.sm),
        _FiturUtamaGrid(),
        const SizedBox(height: AppSpacing.md),

        // ------------------------------------------------ Ringkasan keuangan
        _FinanceCard(
          ringkasanValue: ringkasanValue,
          onOpenFinance: () => ref.read(siswaTabIndexProvider.notifier).set(2),
        ),
        const SizedBox(height: AppSpacing.md),

        // ------------------------------------------------ Jadwal hari ini
        SectionHeader(
          title: 'Jadwal Hari Ini',
          subtitle: data.namaHari,
          action: TextButton(
            onPressed: () => context.push('/siswa/jadwal'),
            child: const Text('Lihat Semua'),
          ),
        ),
        if (data.jadwalHariIni.isEmpty)
          const InfoCard(
            child: Row(
              children: [
                Icon(Icons.event_available_rounded),
                SizedBox(width: AppSpacing.sm),
                Expanded(child: Text('Tidak ada jadwal hari ini.')),
              ],
            ),
          )
        else
          ...data.jadwalHariIni.map((j) => _JadwalTile(item: j)),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _JadwalTile extends StatelessWidget {
  const _JadwalTile({required this.item});

  final JadwalItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: ListTile(
        leading: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              item.jamKe != null ? 'Ke-${item.jamKe}' : '—',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            if (item.mulai != null)
              Text(
                item.mulai!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
          ],
        ),
        onTap: () => context.push('/siswa/jadwal'),
        title: Text(item.mapelNama),
        subtitle: Text(
          [
            if (item.selesai != null) '${item.mulai ?? ''}–${item.selesai}',
            if (item.guruNama != null) item.guruNama!,
          ].join(' · '),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, size: 20),
      ),
    );
  }
}

/// Hero emerald utama (badan identitas + status + kelas), melengkung radius
/// yang kuat dan fokus, sesuai arsitektur desain utama.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.siswa});

  final BerandaSiswa siswa;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // TA/semester sudah ditampilkan pada baris khusus di bawah nama, jadi
    // tidak diulang di sini.
    final info = [
      if (siswa.nis != null) 'NIS ${siswa.nis}',
      if (siswa.status != null) siswa.status!,
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: scheme.primary, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Selamat Datang',
            style: textTheme.labelLarge?.copyWith(color: scheme.onPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            siswa.nama ?? 'Siswa',
            style: textTheme.titleLarge?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            [
              if (siswa.konteks.tahunAjaranNama != null)
                siswa.konteks.tahunAjaranNama!,
              if (siswa.konteks.semesterNama != null)
                'Semester ${siswa.konteks.semesterNama}',
            ].join(' · '),
            style: textTheme.titleSmall?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (info.isNotEmpty)
            Text(
              info,
              style: textTheme.bodySmall?.copyWith(color: scheme.onPrimary),
            ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                child: Text(
                  Formatters.initials(siswa.nama),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  siswa.kelas.map((k) => k.nama).join(', '),
                  style: textTheme.titleSmall?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (siswa.konteks.valid)
                StatusBadge(label: 'Aktif', color: AppColors.primaryAccent),
            ],
          ),
        ],
      ),
    );
  }
}

/// Grid 3 kolom × 2 baris; outer card persegi 1:1 `_FiturCard.cardSize`
/// (88 logical px), tidak memenuhi seluruh lebar cell, diposisikan di tengah
/// setiap cell. Cell persegi `card + gap`; jarak horizontal & vertikal
/// antarkartu tepat `_gap` (12, target 10–12); grid di tengah. Semua kartu
/// dimensi seragam. Tidak memakai `childAspectRatio`; ukuran card dibatasi
/// (`_CenteredSquareGridDelegate`, bukan proporsi lebar layar).
class _FiturUtamaGrid extends StatelessWidget {
  const _FiturUtamaGrid();

  static const int _crossAxisCount = 3;
  static const double _gap = AppSpacing.sm; // 12, target 10–12.

  @override
  Widget build(BuildContext context) {
    final items = _fiturList(context);
    // Lebar total grid agar 3 kolom rapi & di tengah; card tidak memenuhi cell.
    final gridWidth = _crossAxisCount * (_FiturCard.cardSize + _gap) - _gap;
    return Center(
      child: SizedBox(
        width: gridWidth,
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: items.length,
          gridDelegate: const _CenteredSquareGridDelegate(
            crossAxisCount: _crossAxisCount,
            cardSize: _FiturCard.cardSize,
            gap: _gap,
          ),
          itemBuilder: (context, i) => _FiturCard(item: items[i]),
        ),
      ),
    );
  }
}

/// `SliverGridDelegate` persegi 1:1: cell `card + gap`, child `_FiturCard`
/// memenuhi cell & meng-`Center`-kan kartu `cardSize`, sehingga kartu persegi,
/// tidak memenuhi cell, di tengah setiap cell, jarak antarkartu tepat `gap`.
class _CenteredSquareGridDelegate extends SliverGridDelegate {
  const _CenteredSquareGridDelegate({
    required this.crossAxisCount,
    required this.cardSize,
    required this.gap,
  });

  final int crossAxisCount;
  final double cardSize;
  final double gap;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final stride = cardSize + gap;
    return SliverGridRegularTileLayout(
      crossAxisCount: crossAxisCount,
      mainAxisStride: stride,
      crossAxisStride: stride,
      childMainAxisExtent: stride,
      childCrossAxisExtent: stride,
      reverseCrossAxis: axisDirectionIsReversed(constraints.crossAxisDirection),
    );
  }

  @override
  bool shouldRelayout(covariant _CenteredSquareGridDelegate oldDelegate) =>
      oldDelegate.crossAxisCount != crossAxisCount ||
      oldDelegate.cardSize != cardSize ||
      oldDelegate.gap != gap;
}

class _FiturCard extends StatelessWidget {
  const _FiturCard({required this.item});

  /// Ukuran outer card (logical pixels), persegi 1:1. Target 84–88; awal 88.
  static const double cardSize = 88;

  /// Container ikon (logical pixels).
  static const double iconBoxSize = 28;

  /// Ukuran ikon (logical pixels). Target 16–17.
  static const double iconSize = 16;

  /// Ukuran label nama fitur (logical pixels). Target 11–12.
  static const double labelFontSize = 12;

  /// Jarak vertikal ikon → label (logical pixels). Target 5–6.
  static const double iconLabelGap = 6;

  final _FiturSiswaItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // Kartu 88×88 dibatasi & diposisikan di tengah setiap cell (tidak
    // memenuhi seluruh lebar kolom); seluruh kartu tetap clickable.
    return Center(
      child: SizedBox(
        width: cardSize,
        height: cardSize,
        child: Material(
          color: scheme.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            side: const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            onTap: item.onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxs),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: iconBoxSize,
                    height: iconBoxSize,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(AppSpacing.radius),
                    ),
                    child: Icon(
                      item.icon,
                      size: iconSize,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: iconLabelGap),
                  SizedBox(
                    width: cardSize - AppSpacing.xxs * 2,
                    child: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: textTheme.labelLarge?.copyWith(
                        fontSize: labelFontSize,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMain,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FiturSiswaItem {
  const _FiturSiswaItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
}

List<_FiturSiswaItem> _fiturList(BuildContext context) => [
  _FiturSiswaItem(
    icon: Icons.calendar_month_rounded,
    title: 'Jadwal',
    onTap: () => context.push('/siswa/jadwal'),
  ),
  _FiturSiswaItem(
    icon: Icons.fact_check_outlined,
    title: 'Absensi',
    onTap: () => context.push('/siswa/absensi'),
  ),
  _FiturSiswaItem(
    icon: Icons.grade_rounded,
    title: 'Nilai',
    onTap: () => context.push('/siswa/nilai'),
  ),
  _FiturSiswaItem(
    icon: Icons.description_rounded,
    title: 'Rapor',
    onTap: () => context.push('/siswa/rapor'),
  ),
  _FiturSiswaItem(
    icon: Icons.campaign_rounded,
    title: 'Pengumuman',
    onTap: () => context.push('/siswa/pengumuman'),
  ),
  _FiturSiswaItem(
    icon: Icons.notifications_rounded,
    title: 'Notifikasi',
    onTap: () => context.push('/siswa/notifikasi'),
  ),
];

class _FinanceCard extends ConsumerWidget {
  const _FinanceCard({
    required this.ringkasanValue,
    required this.onOpenFinance,
  });

  final AsyncValue<RingkasanKeuangan> ringkasanValue;
  final VoidCallback onOpenFinance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: ringkasanValue.when(
          loading: () => const Row(
            children: [
              CircularProgressIndicator(strokeWidth: 2),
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
                onPressed: () => ref.invalidate(ringkasanProvider),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
          data: (ringkasan) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_rounded,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text('Keuangan', style: textTheme.titleMedium),
                    ),
                    TextButton(
                      onPressed: onOpenFinance,
                      child: const Text('Detail'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        label: 'Sisa kewajiban',
                        value: Formatters.rupiah(ringkasan.sisaKewajiban),
                      ),
                    ),
                    Expanded(
                      child: _MiniStat(
                        label: 'Saldo',
                        value: Formatters.rupiah(ringkasan.saldo),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        Text(value, style: textTheme.titleMedium),
      ],
    );
  }
}
