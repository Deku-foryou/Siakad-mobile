import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_empty_view.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../shared/data/paged_state.dart';
import '../../application/kelas_providers.dart';
import '../../data/models/kelas.dart';

/// Halaman Kelas siswa (Compact Information Dashboard, Clean Light-First M3).
///
/// Read-only. Tidak menampilkan data pribadi sensitif. API/business logic
/// tidak diubah. Tidak ada perubahan desain global.
class SiswaKelasPage extends ConsumerWidget {
  const SiswaKelasPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kelasAsync = ref.watch(kelasAktifProvider);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSpacing.minTouch,
        titleSpacing: 0,
        automaticallyImplyLeading: true,
        title: const SizedBox.shrink(),
      ),
      body: SafeArea(
        top: false,
        child: kelasAsync.when(
          loading: () => const AppLoading(),
          error: (e, _) => AppErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(kelasAktifProvider),
          ),
          data: (result) {
            final kelas = result.pertama;
            if (kelas == null) {
              return const AppEmptyView(
                icon: Icons.groups_rounded,
                title: 'Belum Terdaftar di Kelas',
                message:
                    'Anda belum terdaftar pada kelas aktif pada tahun ajaran & '
                    'semester berjalan. Hubungi administrator sekolah.',
              );
            }
            return _KelasContent(kelas: kelas, konteks: result.konteks);
          },
        ),
      ),
    );
  }
}

class _KelasContent extends ConsumerWidget {
  const _KelasContent({required this.kelas, required this.konteks});

  final KelasInfo kelas;
  final KelasKonteks konteks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(kelasAktifProvider),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.gutter,
          AppSpacing.xs,
          AppSpacing.gutter,
          AppSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _KelasHeader(kelas: kelas),
            const SizedBox(height: AppSpacing.md),
            _KelasInfoCard(kelas: kelas, konteks: konteks),
            const SizedBox(height: AppSpacing.sm + 4),
            _WaliKelasCard(kelas: kelas),
            const SizedBox(height: AppSpacing.sm + 4),
            _AbsensiKelasSection(kelasId: kelas.id),
            const SizedBox(height: AppSpacing.sm + 4),
            _TemanSekelasSection(
              kelasId: kelas.id,
              jumlahSiswa: kelas.jumlahSiswa,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Header
// ============================================================================

class _KelasHeader extends StatelessWidget {
  const _KelasHeader({required this.kelas});

  final KelasInfo kelas;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final badges = <String>[
      if ((kelas.tingkat ?? '').trim().isNotEmpty) kelas.tingkat!.trim(),
      if ((kelas.jurusanNama ?? '').trim().isNotEmpty)
        kelas.jurusanNama!.trim(),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RUANG BELAJAR',
          style: textTheme.labelSmall?.copyWith(
            color: scheme.primary,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          kelas.nama.isEmpty ? 'Kelas' : kelas.nama,
          style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (badges.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [for (final b in badges) _HeaderBadge(label: b)],
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Informasi kelas, wali kelas, absensi, dan teman sekelas.',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _HeaderBadge extends StatelessWidget {
  const _HeaderBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ============================================================================
// Kelas info card -> grid 2 kolom
// ============================================================================

class _KelasInfoCard extends StatelessWidget {
  const _KelasInfoCard({required this.kelas, required this.konteks});

  final KelasInfo kelas;
  final KelasKonteks konteks;

  @override
  Widget build(BuildContext context) {
    // Item non-null saja; tidak menampilkan dummy. Grid menyesuaikan agar
    // tidak ada ruang kosong aneh pada item opsional.
    final items = <_InfoItem>[
      _InfoItem('Tingkat', _nonEmpty(kelas.tingkat) ?? '-'),
      _InfoItem('Rombel', _nonEmpty(kelas.rombel) ?? '-'),
      _InfoItem('Jenis Induk', _nonEmpty(kelas.jenis) ?? '-'),
      if (_nonEmpty(kelas.jurusanNama) != null)
        _InfoItem('Jurusan', kelas.jurusanNama!.trim()),
      _InfoItem(
        'Tahun Ajaran',
        _nonEmpty(kelas.tahunAjaranNama) ??
            _nonEmpty(konteks.tahunAjaranNama) ??
            '-',
      ),
      _InfoItem(
        'Semester',
        _nonEmpty(kelas.semesterNama) ?? _nonEmpty(konteks.semesterNama) ?? '-',
      ),
      _InfoItem('Jumlah Siswa', '${kelas.jumlahSiswa} siswa'),
    ];

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: _InfoGrid(items: items),
    );
  }

  static String? _nonEmpty(String? v) {
    final t = v?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}

class _InfoItem {
  const _InfoItem(this.label, this.value);
  final String label;
  final String value;
}

class _InfoGrid extends StatelessWidget {
  const _InfoGrid({required this.items});

  final List<_InfoItem> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Grid 2 kolom proporsional; fallback 1 kolom pada lebar sangat sempit.
        final twoCols = constraints.maxWidth >= 300;
        final gap = AppSpacing.sm;

        if (!twoCols) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i != 0) const SizedBox(height: AppSpacing.sm),
                _InfoCell(item: items[i]),
              ],
            ],
          );
        }

        // Pasang per dua; sel terakhir bila ganjil tetap proporsional.
        final rows = <List<_InfoItem>>[];
        for (var i = 0; i < items.length; i += 2) {
          rows.add(
            items.sublist(i, i + 2 > items.length ? items.length : i + 2),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var r = 0; r < rows.length; r++) ...[
              if (r != 0) const SizedBox(height: AppSpacing.sm),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _InfoCell(item: rows[r][0])),
                    SizedBox(width: gap),
                    if (rows[r].length > 1)
                      Expanded(child: _InfoCell(item: rows[r][1]))
                    else
                      const Expanded(child: SizedBox.shrink()),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _InfoCell extends StatelessWidget {
  const _InfoCell({required this.item});

  final _InfoItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            item.label.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.value,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            // Teks panjang membungkus, tidak dipotong.
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Wali kelas -> compact horizontal
// ============================================================================

class _WaliKelasCard extends StatelessWidget {
  const _WaliKelasCard({required this.kelas});

  final KelasInfo kelas;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final nama = kelas.waliKelasNama?.trim();
    final initial = (nama != null && nama.isNotEmpty)
        ? nama[0].toUpperCase()
        : '?';

    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 4,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: scheme.primaryContainer,
            child: Text(
              initial,
              style: TextStyle(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm + 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WALI KELAS',
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  (nama == null || nama.isEmpty) ? 'Belum ditentukan' : nama,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Absensi kelas -> 4 indikator (adaptif)
// ============================================================================

class _AbsensiKelasSection extends ConsumerWidget {
  const _AbsensiKelasSection({required this.kelasId});

  final int kelasId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final absensi = ref.watch(kelasAbsensiProvider(kelasId));
    final notifier = ref.read(kelasAbsensiProvider(kelasId).notifier);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader(
            title: 'Absensi kelas',
            subtitle: 'Rekap kehadiran kelas (agregat, tanpa detail pribadi).',
          ),
          const SizedBox(height: AppSpacing.sm),
          _DateFilter(tanggal: absensi.tanggal, onPick: notifier.setTanggal),
          const SizedBox(height: AppSpacing.sm + 4),
          if (absensi.busy && absensi.summary.total == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: AppLoading(),
            )
          else if (absensi.error != null)
            AppErrorView(message: absensi.error!, onRetry: notifier.load)
          else
            _SummaryGrid(summary: absensi.summary),
          if (absensi.riwayat.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Riwayat absensi kelas',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final h in absensi.riwayat.take(7)) _RiwayatRow(hari: h),
          ],
        ],
      ),
    );
  }
}

class _DateFilter extends StatelessWidget {
  const _DateFilter({required this.tanggal, required this.onPick});

  final String? tanggal;
  final ValueChanged<String?> onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            final initial = DateTime.tryParse(tanggal ?? '') ?? DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: initial,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (picked != null) onPick(_format(picked));
          },
          icon: const Icon(Icons.event_rounded, size: 18),
          label: Text(tanggal ?? 'Semua tanggal'),
        ),
        if (tanggal != null)
          IconButton(
            onPressed: () => onPick(null),
            icon: const Icon(Icons.close_rounded, size: 18),
            tooltip: 'Hapus filter tanggal',
            color: scheme.onSurfaceVariant,
          ),
      ],
    );
  }

  static String _format(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.summary});

  final KelasAbsensi summary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = <_Stat>[
      _Stat('Hadir', summary.hadir, scheme.primary),
      _Stat('Sakit', summary.sakit, scheme.tertiary),
      _Stat('Izin', summary.izin, scheme.secondary),
      _Stat('Alpa', summary.alpha, scheme.error),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary.persenHadir != null) ...[
          Text(
            'Kehadiran ${summary.persenHadir}',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            '${summary.total} tercatat dari ${summary.jumlahSiswa} siswa',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.sm + 4),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            // 4 kolom bila lebar memadai; adaptif tanpa memotong angka.
            final cols = constraints.maxWidth >= 320
                ? 4
                : (constraints.maxWidth >= 200 ? 2 : 1);
            final gap = AppSpacing.xs;
            final cellWidth = (constraints.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final s in items)
                  SizedBox(
                    width: cellWidth,
                    child: _StatTile(stat: s),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Stat {
  const _Stat(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.stat});

  final _Stat stat;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${stat.value}',
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: stat.color,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            stat.label,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _RiwayatRow extends StatelessWidget {
  const _RiwayatRow({required this.hari});

  final KelasAbsensiHari hari;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(hari.tanggal, style: textTheme.bodySmall)),
          Flexible(
            child: Text(
              'H ${hari.hadir} · S ${hari.sakit} · I ${hari.izin} · A ${hari.alpha}',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Teman sekelas -> compact, count + lihat semua
// ============================================================================

class _TemanSekelasSection extends ConsumerStatefulWidget {
  const _TemanSekelasSection({
    required this.kelasId,
    required this.jumlahSiswa,
  });

  final int kelasId;
  final int jumlahSiswa;

  @override
  ConsumerState<_TemanSekelasSection> createState() =>
      _TemanSekelasSectionState();
}

class _TemanSekelasSectionState extends ConsumerState<_TemanSekelasSection> {
  bool _expanded = false;
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kelasId = widget.kelasId;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: SectionHeader(
                  title: 'Teman sekelas',
                  subtitle: 'Daftar siswa di rombel yang sama.',
                  padding: EdgeInsets.zero,
                ),
              ),
              _CountChip(count: widget.jumlahSiswa),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!_expanded)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _expanded = true),
                icon: const Icon(Icons.groups_rounded, size: 18),
                label: Text(
                  widget.jumlahSiswa > 0
                      ? 'Lihat semua (${widget.jumlahSiswa})'
                      : 'Lihat daftar',
                ),
              ),
            )
          else ...[
            _TemanSekelasList(
              kelasId: kelasId,
              controller: _controller,
              onCollapse: () => setState(() => _expanded = false),
            ),
          ],
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Text(
        '$count siswa',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _TemanSekelasList extends ConsumerWidget {
  const _TemanSekelasList({
    required this.kelasId,
    required this.controller,
    required this.onCollapse,
  });

  final int kelasId;
  final TextEditingController controller;
  final VoidCallback onCollapse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(kelasAnggotaProvider(kelasId));
    final notifier = ref.read(kelasAnggotaProvider(kelasId).notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          textInputAction: TextInputAction.search,
          onChanged: notifier.setQuery,
          onSubmitted: notifier.setQuery,
          decoration: const InputDecoration(
            hintText: 'Cari nama…',
            prefixIcon: Icon(Icons.search_rounded),
            isDense: true,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.refreshing && state.items.isEmpty)
          const AppLoading()
        else if (state.error != null && state.items.isEmpty)
          AppErrorView(message: state.error!, onRetry: notifier.refresh)
        else if (state.isEmpty)
          const AppEmptyView(
            icon: Icons.group_off_rounded,
            title: 'Tidak Ada Teman Sekelas',
            message: 'Belum ada siswa lain di rombel ini.',
          )
        else ...[
          for (final a in state.items) _AnggotaTile(anggota: a),
          const SizedBox(height: AppSpacing.xs),
          _PaginationBar(state: state, onMore: notifier.loadMore),
        ],
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onCollapse,
            icon: const Icon(Icons.expand_less_rounded, size: 18),
            label: const Text('Sembunyikan'),
          ),
        ),
      ],
    );
  }
}

class _AnggotaTile extends StatelessWidget {
  const _AnggotaTile({required this.anggota});

  final KelasAnggota anggota;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foto = anggota.foto;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: scheme.primaryContainer,
            backgroundImage: (foto != null && foto.isNotEmpty)
                ? NetworkImage(foto)
                : null,
            child: (foto == null || foto.isEmpty)
                ? Text(
                    anggota.nama.isNotEmpty
                        ? anggota.nama[0].toUpperCase()
                        : '?',
                    style: TextStyle(color: scheme.onPrimaryContainer),
                  )
                : null,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              anggota.nama.isEmpty ? 'Tanpa nama' : anggota.nama,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({required this.state, required this.onMore});

  final PagedState<KelasAnggota> state;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = state.meta?.total;
    final shown = state.items.length;

    return Column(
      children: [
        if (total != null)
          Text(
            'Menampilkan $shown dari $total siswa',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        if (state.hasMore) ...[
          const SizedBox(height: AppSpacing.xs),
          OutlinedButton.icon(
            onPressed: state.busy ? null : onMore,
            icon: state.busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.expand_more_rounded),
            label: const Text('Muat lebih'),
          ),
        ],
      ],
    );
  }
}
