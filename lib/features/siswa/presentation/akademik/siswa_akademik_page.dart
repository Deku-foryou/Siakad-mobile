import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_widgets.dart';

/// Tab Akademik — menu fitur akademik siswa.
class SiswaAkademikPage extends StatelessWidget {
  const SiswaAkademikPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.gutter,
          AppSpacing.lg,
          AppSpacing.gutter,
          AppSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppPageHeader(
              eyebrow: 'Ruang belajar',
              title: 'Akademik',
              subtitle: 'Semua data akademik Anda dalam satu tempat.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              color: scheme.primaryContainer,
              borderColor: scheme.primary.withValues(alpha: 0.14),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Icon(
                      Icons.auto_stories_rounded,
                      size: 19,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Jadwal, absensi, nilai, dan rapor berasal langsung dari '
                      'sistem sekolah.',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onPrimaryContainer,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(
              title: 'Menu Akademik',
              subtitle: 'Pilih fitur yang ingin Anda buka.',
            ),
            const SizedBox(height: AppSpacing.xs),
            _MenuGrid(
              children: [
                MenuCard(
                  icon: Icons.calendar_month_rounded,
                  title: 'Jadwal',
                  subtitle: 'Jadwal pelajaran per hari',
                  onTap: () => context.push('/siswa/jadwal'),
                ),
                MenuCard(
                  icon: Icons.fact_check_outlined,
                  title: 'Absensi',
                  subtitle: 'Harian, periode, dan per jam',
                  onTap: () => context.push('/siswa/absensi'),
                ),
                MenuCard(
                  icon: Icons.group_rounded,
                  title: 'Kelas',
                  subtitle: 'Lihat informasi dan teman sekelas.',
                  onTap: () => context.push('/siswa/kelas'),
                ),
                MenuCard(
                  icon: Icons.grade_rounded,
                  title: 'Nilai',
                  subtitle: 'Nilai akhir rapor final',
                  onTap: () => context.push('/siswa/nilai'),
                ),
                MenuCard(
                  icon: Icons.description_rounded,
                  title: 'Rapor',
                  subtitle: 'Daftar dan detail rapor final',
                  onTap: () => context.push('/siswa/rapor'),
                ),
                MenuCard(
                  icon: Icons.campaign_rounded,
                  title: 'Pengumuman',
                  subtitle: 'Pengumuman dari sekolah',
                  onTap: () => context.push('/siswa/pengumuman'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Grid 2 kolom tanpa fixed aspect ratio.
///
/// Setiap kartu diukur berdasarkan konten (`IntrinsicHeight`) sehingga
/// teks yang lebih panjang (mis. saat text scaling 1.5/2.0) tidak pernah
/// menghasilkan `RenderFlex overflow`; tinggi seluruh kartu dalam satu
/// baris tetap konsisten.
class _MenuGrid extends StatelessWidget {
  const _MenuGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <List<Widget>>[];
    for (var i = 0; i < children.length; i += 2) {
      rows.add(
        children.sublist(i, i + 2 > children.length ? children.length : i + 2),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final halfWidth = (constraints.maxWidth - AppSpacing.xs) / 2;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var r = 0; r < rows.length; r++) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: halfWidth, child: rows[r][0]),
                    SizedBox(width: AppSpacing.xs),
                    if (rows[r].length > 1)
                      SizedBox(width: halfWidth, child: rows[r][1])
                    else
                      SizedBox(width: halfWidth),
                  ],
                ),
              ),
              if (r != rows.length - 1) const SizedBox(height: AppSpacing.xs),
            ],
          ],
        );
      },
    );
  }
}
