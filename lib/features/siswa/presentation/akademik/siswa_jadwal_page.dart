import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/app_empty_view.dart';
import '../../application/siswa_providers.dart';
import '../../data/models/beranda.dart';

/// Jadwal siswa: filter hari / tanggal. Tanggal menang atas hari bila diisi
/// (perilaku backend). Data kanonis dari backend.
class SiswaJadwalPage extends ConsumerStatefulWidget {
  const SiswaJadwalPage({super.key});

  @override
  ConsumerState<SiswaJadwalPage> createState() => _SiswaJadwalPageState();
}

class _SiswaJadwalPageState extends ConsumerState<SiswaJadwalPage> {
  /// hari 1..7 atau null = semua
  int? _hari;

  /// tanggal terpilih ('YYYY-MM-DD'); bila diisi, param tanggal yang dipakai
  String? _tanggal;

  @override
  Widget build(BuildContext context) {
    final jadwal = ref.watch(jadwalProvider((_tanggal, _hari)));

    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal Pelajaran')),
      body: SafeArea(
        child: Column(
          children: [
            // ------------------------------------------- Filter hari
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                children: [
                  _chip(null, 'Semua'),
                  for (var h = 1; h <= 7; h++) _chip(h, Formatters.namaHari(h)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickTanggal,
                      icon: const Icon(Icons.event_rounded, size: 18),
                      label: Text(
                        _tanggal == null
                            ? 'Tanggal…'
                            : Formatters.tanggalPendek(_tanggal),
                        softWrap: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  if (_tanggal != null)
                    Flexible(
                      child: TextButton(
                        onPressed: () => setState(() => _tanggal = null),
                        child: const Text('Hapus tanggal', softWrap: true),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Divider(height: 1),
            // ------------------------------------------- Daftar
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(jadwalProvider((_tanggal, _hari)));
                  await ref.read(jadwalProvider((_tanggal, _hari)).future);
                },
                child: jadwal.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, _) => ListView(
                    children: [
                      AsyncValueView<void>(
                        value: AsyncValue.error(error, StackTrace.current),
                        onRetry: () =>
                            ref.invalidate(jadwalProvider((_tanggal, _hari))),
                        data: (_) => const SizedBox.shrink(),
                      ),
                    ],
                  ),
                  data: (data) => _JadwalList(data: data),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(int? hari, String label) {
    final selected = _hari == hari && _tanggal == null;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() {
          _hari = hari;
          _tanggal = null; // tanggal menang — bersihkan agar chip aktif
        }),
      ),
    );
  }

  Future<void> _pickTanggal() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggal != null ? DateTime.parse(_tanggal!) : now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) {
      setState(() {
        _tanggal =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }
}

class _JadwalList extends StatelessWidget {
  const _JadwalList({required this.data});

  final JadwalResponse data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (data.jadwal.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 64),
          AppEmptyView(
            icon: Icons.event_available_rounded,
            title: 'Tidak Ada Jadwal',
            message: 'Tidak ada jadwal pelajaran untuk filter ini.',
          ),
        ],
      );
    }

    // Kelompokkan per hari (backend mengembalikan item terurut).
    final konteksLine = [
      if (data.konteks.tahunAjaranNama != null)
        'TA ${data.konteks.tahunAjaranNama}',
      if (data.konteks.semesterNama != null)
        'Semester ${data.konteks.semesterNama}',
    ].join(' · ');

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: data.jadwal.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text(
              [
                if (data.namaHari != null) data.namaHari!,
                if (data.tanggal != null)
                  Formatters.tanggalPendek(data.tanggal),
                if (konteksLine.isNotEmpty) konteksLine,
              ].join(' · '),
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          );
        }
        final item = data.jadwal[index - 1];
        return _JadwalCard(item: item);
      },
    );
  }
}

/// Kartu jadwal yang tinggi menyesuaikan konten (tanpa fixed height, tanpa
/// clipping). Kolom jam `Column mainAxisSize.min` di dalam `SizedBox` lebar
/// tetap + `Expanded` mata pelajaran/guru, mencegah RenderFlex overflow
/// vertikal 6px pada `ListTile.leading`, nama panjang, format waktu, jam 1/2
/// digit, text scaling besar, layar sempit.
class _JadwalCard extends StatelessWidget {
  const _JadwalCard({required this.item});

  final JadwalItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kolom informasi jam pelajaran: min height, tidak fixed height.
            SizedBox(
              width: 72,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    item.jamKe != null ? 'Jam ${item.jamKe}' : '—',
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: textTheme.titleMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (item.mulai != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          item.mulai!,
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (item.selesai != null)
                          Text(
                            item.selesai!,
                            textAlign: TextAlign.center,
                            softWrap: true,
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            // Mata pelajaran + guru: Expanded + wrapping, tidak terpotong.
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.mapelNama,
                    softWrap: true,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    item.guruNama ?? '-',
                    softWrap: true,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
