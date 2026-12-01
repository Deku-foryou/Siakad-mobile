import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
            loading: () => const AppLoadingState(message: 'Memuat beranda…'),
            error: (error, _) => ListView(
              padding: const EdgeInsets.all(AppSpacing.gutter),
              children: [
                AppErrorRetry(
                  message:
                      'Gagal memuat data.\n${AsyncValueView.errorMessage(error)}',
                  onRetry: () => ref.invalidate(berandaProvider),
                  padding: EdgeInsets.zero,
                ),
              ],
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
    final textTheme = Theme.of(context).textTheme;
    final siswa = data;
    final kelas = siswa.kelas.map((k) => k.nama).join(', ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.gutter,
        AppSpacing.lg,
        AppSpacing.gutter,
        AppSpacing.xxl,
      ),
      children: [
        // Satu kartu identitas siswa (konsisten dengan kartu Keuangan):
        // school header di luar; greeting/nama/avatar/metadata/status di dalam.
        AppCard(
          color: scheme.primaryContainer,
          borderColor: scheme.primary.withValues(alpha: 0.14),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: _SiswaGreetingHeader(siswa: siswa, kelas: kelas),
        ),
        const SizedBox(height: AppSpacing.lg),

        // ------------------------------------------------ Konteks akademik
        if (siswa.konteks.peringatan.isNotEmpty)
          ...siswa.konteks.peringatan.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppBanner(message: p, tone: BannerTone.warning),
            ),
          ),

        // ------------------------------------------------ Menu cepat (grid)
        SectionHeader(
          title: 'Menu cepat',
          subtitle: 'Akses langsung ke fitur akademik Anda',
          padding: const EdgeInsets.only(
            top: AppSpacing.sm,
            bottom: AppSpacing.sm,
          ),
          action: TextButton(
            onPressed: () => ref.read(siswaTabIndexProvider.notifier).set(1),
            child: const Text('Semua'),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        _FiturUtamaGrid(),
        const SizedBox(height: AppSpacing.lg),

        // ------------------------------------------------ Ringkasan keuangan
        _FinanceCard(
          ringkasanValue: ringkasanValue,
          onOpenFinance: () => ref.read(siswaTabIndexProvider.notifier).set(2),
        ),
        const SizedBox(height: AppSpacing.lg),

        // ------------------------------------------------ Jadwal hari ini
        SectionHeader(
          title: 'Jadwal Hari Ini',
          subtitle: data.namaHari,
          action: TextButton(
            onPressed: () => context.push('/siswa/jadwal'),
            child: const Text('Lihat semua'),
          ),
        ),
        if (data.jadwalHariIni.isEmpty)
          AppCard(
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: Icon(
                    Icons.event_available_rounded,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Tidak ada jadwal hari ini.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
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
                for (var i = 0; i < data.jadwalHariIni.length; i++) ...[
                  _JadwalTile(item: data.jadwalHariIni[i]),
                  if (i != data.jadwalHariIni.length - 1)
                    Divider(height: 1, color: scheme.outlineVariant),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Header identitas siswa yang terstruktur: sapaan, nama, avatar, dan metadata
/// akademik (TA, semester, NIS, kelas) dikelompokkan + status sebagai badge
/// tersendiri. Tidak menghapus informasi; tidak satu baris panjang; aman dari
/// overflow pada nama panjang dan layar kecil.
class _SiswaGreetingHeader extends StatelessWidget {
  const _SiswaGreetingHeader({required this.siswa, required this.kelas});

  final BerandaSiswa siswa;
  final String kelas;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final tahunAjaran = siswa.konteks.tahunAjaranNama;
    final semester = siswa.konteks.semesterNama;
    final nis = siswa.nis;
    final status = _statusLabel(siswa.status);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Sapaan sekunder
              Text(
                'Selamat datang kembali',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs + 2),

              // 2. Nama siswa sebagai heading utama
              Text(
                siswa.nama ?? 'Siswa',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.headlineSmall?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w700,
                  height: 1.18,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Metadata akademik dikelompokkan (TA + semester) dan (NIS + kelas).
              _MetaGroup(
                icon: Icons.calendar_today_rounded,
                children: [
                  if (tahunAjaran != null) _MetaText(tahunAjaran),
                  if (tahunAjaran != null && semester != null) _Dot(),
                  if (semester != null) _MetaText('Semester $semester'),
                ],
              ),
              if ((tahunAjaran != null || semester != null) &&
                  (nis != null || kelas.isNotEmpty))
                const SizedBox(height: AppSpacing.xs),
              _MetaGroup(
                icon: Icons.badge_outlined,
                children: [
                  if (nis != null) _MetaText('NIS $nis'),
                  if (nis != null && kelas.isNotEmpty) _Dot(),
                  if (kelas.isNotEmpty) _MetaText(kelas),
                ],
              ),

              // Status siswa sebagai badge tersendiri.
              const SizedBox(height: AppSpacing.sm),
              StatusBadge(
                label: status,
                color: _statusColor(scheme, siswa.status),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),

        // Avatar pendukung proporsional
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.16)),
          ),
          child: Text(
            Formatters.initials(siswa.nama),
            style: textTheme.titleMedium?.copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  static String _statusLabel(String? status) {
    if (status == null || status.trim().isEmpty) return 'Status tidak tersedia';
    final value = status.trim();
    if (value.toLowerCase() == 'aktif') return 'Siswa aktif';
    return value;
  }

  static Color _statusColor(ColorScheme scheme, String? status) {
    switch (status?.toLowerCase()) {
      case 'aktif':
      case 'active':
        return scheme.primary;
      case 'nonaktif':
      case 'non-aktif':
        return scheme.onSurfaceVariant;
      default:
        return scheme.onSurfaceVariant;
    }
  }
}

class _MetaGroup extends StatelessWidget {
  const _MetaGroup({required this.icon, required this.children});

  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Wrap(
        spacing: AppSpacing.xxs,
        runSpacing: AppSpacing.xxs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(icon, size: 13, color: scheme.onSurfaceVariant),
          ...children,
        ],
      ),
    );
  }
}

class _MetaText extends StatelessWidget {
  const _MetaText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Text(
      text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: textTheme.bodySmall?.copyWith(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w500,
        height: 1.3,
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        '·',
        style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
      ),
    );
  }
}

class _JadwalTile extends StatelessWidget {
  const _JadwalTile({required this.item});

  final JadwalItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push('/siswa/jadwal'),
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Padding(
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
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item.jamKe != null ? '${item.jamKe}' : '—',
                    style: textTheme.labelLarge?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Jam',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 9,
                      color: scheme.onPrimaryContainer.withValues(alpha: 0.7),
                      height: 1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.mapelNama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (item.mulai != null && item.selesai != null)
                        '${item.mulai}–${item.selesai}',
                      if (item.guruNama != null) item.guruNama!,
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
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: InkWell(
            onTap: item.onTap,
            borderRadius: BorderRadius.circular(AppSpacing.radius),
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
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: Icon(
                      item.icon,
                      size: iconSize,
                      color: scheme.onPrimaryContainer,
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
                        color: scheme.onSurface,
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
    return AppCard(
      color: scheme.primaryContainer,
      borderColor: scheme.primary.withValues(alpha: 0.14),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: ringkasanValue.when(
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
              color: scheme.onPrimaryContainer,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Ringkasan keuangan tidak tersedia.',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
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
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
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
                      'Keuangan',
                      style: textTheme.titleSmall?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onOpenFinance,
                    child: const Text('Detail'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                Formatters.rupiah(ringkasan.sisaKewajiban),
                style: textTheme.headlineSmall?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                'Sisa kewajiban · saldo ${Formatters.rupiah(ringkasan.saldo)}',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onPrimaryContainer.withValues(alpha: 0.72),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
