import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_empty_view.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../application/pengajuan_izin_wali_providers.dart';
import '../../data/models/pengajuan_izin.dart';

/// Wali kelas: daftar + persetujuan pengajuan izin/sakit.
/// Backend melakukan authorization (kelas tanggung jawab); UI tidak menggantikan.
class PengajuanIzinWaliPage extends ConsumerWidget {
  const PengajuanIzinWaliPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(pengajuanIzinWaliProvider);
    final notifier = ref.read(pengajuanIzinWaliProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengajuan Izin / Sakit')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.gutter),
              child: Wrap(
                spacing: AppSpacing.xs,
                children: [
                  for (final s in const {
                    'menunggu': 'Menunggu',
                    'disetujui': 'Disetujui',
                    'ditolak': 'Ditolak',
                    null: 'Semua',
                  }.entries)
                    ChoiceChip(
                      label: Text(s.value),
                      selected: notifier.status == s.key,
                      onSelected: (_) => notifier.setStatus(s.key),
                    ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: notifier.refresh,
                child: state.refreshing && state.items.isEmpty
                    ? const AppLoading()
                    : state.error != null && state.items.isEmpty
                    ? AppErrorView(
                        message: state.error!,
                        onRetry: notifier.refresh,
                      )
                    : state.isEmpty
                    ? const AppEmptyView(
                        icon: Icons.inbox_rounded,
                        title: 'Tidak Ada Pengajuan',
                        message: 'Tidak ada pengajuan untuk filter ini.',
                      )
                    : ListView(
                        padding: const EdgeInsets.all(AppSpacing.gutter),
                        children: [
                          for (final p in state.items)
                            _WaliTile(p: p, onChanged: notifier.refresh),
                          if (state.hasMore)
                            TextButton(
                              onPressed: state.busy ? null : notifier.loadMore,
                              child: const Text('Muat lebih'),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WaliTile extends ConsumerWidget {
  const _WaliTile({required this.p, required this.onChanged});
  final PengajuanIzin p;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final canDecide = p.menunggu;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  p.siswaNama ?? 'Siswa',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              _badge(p),
            ],
          ),
          if (p.kelasNama != null)
            Text(
              p.kelasNama!,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
            ),
          const SizedBox(height: 4),
          Text(
            '${p.jenis == 'sakit' ? 'Sakit' : 'Izin'} · ${p.tanggalMulai} s/d ${p.tanggalSelesai}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (p.keterangan.isNotEmpty)
            Text(
              p.keterangan,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          if (p.lampiran.isNotEmpty)
            Text(
              'Lampiran: ${p.lampiran.length}',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          if (p.alasanPenolakan != null && p.alasanPenolakan!.isNotEmpty)
            Text(
              'Ditolak: ${p.alasanPenolakan}',
              style: TextStyle(fontSize: 12, color: scheme.error),
            ),
          if (p.riwayat.isNotEmpty)
            Text(
              'Riwayat: ${p.riwayat.length}',
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
          if (canDecide) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => _setujui(context, ref),
                    child: const Text('Setujui'),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _tolak(context, ref),
                    child: const Text('Tolak'),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }

  Widget _badge(PengajuanIzin p) {
    final label = switch (p.status) {
      'menunggu' => 'Menunggu',
      'disetujui' => 'Disetujui',
      'ditolak' => 'Ditolak',
      _ => p.status,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Colors.black12,
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }

  Future<void> _setujui(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Setujui pengajuan?'),
        content: const Text(
          'Persetujuan akan memperbarui absensi harian sesuai rentang tanggal. Tanggal hadir tidak ditimpa. Absensi per jam tidak diubah.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(pengajuanIzinWaliRepositoryProvider).setujui(p.id);
      onChanged();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Disetujui.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _tolak(BuildContext context, WidgetRef ref) async {
    final alasan = await showDialog<String>(
      context: context,
      builder: (c) => _TolakDialog(),
    );
    if (alasan == null || alasan.trim().length < 3) return;
    try {
      await ref
          .read(pengajuanIzinWaliRepositoryProvider)
          .tolak(p.id, alasan.trim());
      onChanged();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Ditolak.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }
}

class _TolakDialog extends StatefulWidget {
  @override
  State<_TolakDialog> createState() => _TolakDialogState();
}

class _TolakDialogState extends State<_TolakDialog> {
  final _c = TextEditingController();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Tolak pengajuan'),
    content: TextField(
      controller: _c,
      maxLines: 3,
      decoration: const InputDecoration(labelText: 'Alasan penolakan (wajib)'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () =>
            _c.text.trim().length >= 3 ? Navigator.pop(context, _c.text) : null,
        child: const Text('Tolak'),
      ),
    ],
  );
}
