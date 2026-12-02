import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_empty_view.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../application/pengajuan_izin_providers.dart';
import '../../data/models/pengajuan_izin.dart';

/// Section pengajuan izin/sakit pada halaman Absensi Saya.
/// `+ Ajukan Izin`, `Pengajuan Saya`, status, alasan penolakan, pembatalan.
/// Tidak mengubah status absensi dari client. Tidak menampilkan data pribadi lain.
class PengajuanIzinSection extends ConsumerWidget {
  const PengajuanIzinSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(pengajuanIzinProvider);
    final notifier = ref.read(pengajuanIzinProvider.notifier);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.gutter,
        AppSpacing.sm,
        AppSpacing.gutter,
        AppSpacing.sm,
      ),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: SectionHeader(
                    title: 'Ajukan Izin / Sakit',
                    subtitle: 'Pengajuan diperiksa wali kelas.',
                    padding: EdgeInsets.zero,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openForm(context, ref),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('+ Ajukan Izin'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const SectionHeader(
              title: 'Pengajuan Saya',
              padding: EdgeInsets.zero,
            ),
            const SizedBox(height: AppSpacing.xs),
            if (state.refreshing && state.items.isEmpty)
              const AppLoading()
            else if (state.error != null && state.items.isEmpty)
              AppErrorView(message: state.error!, onRetry: notifier.refresh)
            else if (state.isEmpty)
              const AppEmptyView(
                icon: Icons.inbox_rounded,
                title: 'Belum Ada Pengajuan',
                message: 'Pengajuan izin/sakit Anda akan tampil di sini.',
              )
            else ...[
              for (final p in state.items)
                _PengajuanTile(
                  p: p,
                  onCancel: p.menunggu ? () => _cancel(context, ref, p) : null,
                ),
              if (state.hasMore)
                TextButton(
                  onPressed: state.busy ? null : notifier.loadMore,
                  child: const Text('Muat lebih'),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    PengajuanIzin p,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Batalkan pengajuan?'),
        content: const Text('Pengajuan menunggu akan dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(pengajuanIzinRepositoryProvider).batalkan(p.id);
      ref.read(pengajuanIzinProvider.notifier).refresh();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Pengajuan dibatalkan.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _openForm(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (c) => PengajuanIzinForm(
        onSubmitted: () => ref.read(pengajuanIzinProvider.notifier).refresh(),
      ),
    );
  }
}

class _PengajuanTile extends StatelessWidget {
  const _PengajuanTile({required this.p, this.onCancel});
  final PengajuanIzin p;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  p.jenis == 'sakit' ? 'Sakit' : 'Izin',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              _StatusBadge(status: p.dibatalkan ? 'dibatalkan' : p.status),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${p.tanggalMulai} s/d ${p.tanggalSelesai}',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (p.keterangan.isNotEmpty)
            Text(
              p.keterangan,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (p.alasanPenolakan != null && p.alasanPenolakan!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Alasan: ${p.alasanPenolakan}',
              style: TextStyle(color: scheme.error, fontSize: 12),
            ),
          ],
          if (onCancel != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onCancel,
                child: const Text('Batalkan'),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = switch (status) {
      'menunggu' => 'Menunggu',
      'disetujui' => 'Disetujui',
      'ditolak' => 'Ditolak',
      _ => 'Dibatalkan',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Form pengajuan. Field: Jenis, Tanggal mulai, Tanggal selesai, Keterangan.
/// Validasi client + backend. (Lampiran opsional backend; Flutter butuh paket
/// file picker yang belum ada — lihat catatan.)
class PengajuanIzinForm extends ConsumerStatefulWidget {
  const PengajuanIzinForm({super.key, required this.onSubmitted});
  final FutureOr<void> Function() onSubmitted;
  @override
  ConsumerState<PengajuanIzinForm> createState() => _PengajuanIzinFormState();
}

class _PengajuanIzinFormState extends ConsumerState<PengajuanIzinForm> {
  final _formKey = GlobalKey<FormState>();
  String _jenis = 'sakit';
  DateTime? _mulai;
  DateTime? _selesai;
  final _keterangan = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _keterangan.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pick(bool start) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _mulai = picked;
        if (_selesai != null && _selesai!.isBefore(picked)) _selesai = null;
      } else {
        _selesai = picked;
      }
    });
  }

  Future<void> _submit() async {
    // ---- Cegah double submission ----
    if (_submitting) return;

    // ---- Validasi client (backend tetap sumber kebenaran) ----
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid) return;

    if (_mulai == null) {
      _showError('Tanggal mulai wajib diisi.');
      return;
    }
    if (_selesai == null) {
      _showError('Tanggal selesai wajib diisi.');
      return;
    }
    if (_selesai!.isBefore(_mulai!)) {
      _showError('Tanggal selesai tidak boleh sebelum tanggal mulai.');
      return;
    }
    if (_keterangan.text.trim().length < 3) {
      _showError('Keterangan wajib diisi (minimal 3 karakter).');
      return;
    }

    if (!mounted) return;
    setState(() => _submitting = true);
    try {
      // Jangan menyatakan berhasil sebelum backend mengonfirmasi tersimpan.
      await ref
          .read(pengajuanIzinRepositoryProvider)
          .ajukan(
            jenis: _jenis,
            tanggalMulai: _fmt(_mulai!),
            tanggalSelesai: _fmt(_selesai!),
            keterangan: _keterangan.text.trim(),
          );

      // Refresh riwayat dari backend (tanpa optimistic update; tidak duplikat).
      // Tidak memblokir penutupan form; kegagalan refresh tidak mengubah hasil submit.
      try {
        await widget.onSubmitted();
      } catch (_) {
        // submit sudah tersimpan backend; refresh riwayat boleh di-retry manual.
      }

      if (!mounted) return;
      // Pastikan loading berhenti SEBELUM menutup sheet.
      setState(() => _submitting = false);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(content: Text('Pengajuan berhasil dikirim.')),
      );
    } catch (e) {
      // loading selalu berakhir; input tidak dihapus; error jelas & bisa retry.
      if (mounted) setState(() => _submitting = false);
      _showError(_pesanAman(e));
    } finally {
      // jaring pengaman: selalu reset; aman bila sudah dispose.
      if (mounted && _submitting) setState(() => _submitting = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String _pesanAman(Object e) {
    // tidak menampilkan stack trace/internal server.
    final s = e.toString();
    // Pangkas potensi detail internal; tetap beri pesan bisa dipahami.
    if (s.isEmpty) return 'Pengajuan gagal. Coba lagi.';
    return s.length > 240 ? '${s.substring(0, 240)}…' : s;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: AppSpacing.gutter,
        right: AppSpacing.gutter,
        top: AppSpacing.md,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ajukan Izin / Sakit',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _jenis,
                decoration: const InputDecoration(labelText: 'Jenis'),
                items: const [
                  DropdownMenuItem(value: 'sakit', child: Text('Sakit')),
                  DropdownMenuItem(value: 'izin', child: Text('Izin')),
                ],
                onChanged: (v) => setState(() => _jenis = v ?? 'sakit'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: () => _pick(true),
                icon: const Icon(Icons.event_rounded, size: 18),
                label: Text(_mulai == null ? 'Tanggal mulai' : _fmt(_mulai!)),
              ),
              const SizedBox(height: AppSpacing.xs),
              OutlinedButton.icon(
                onPressed: () => _pick(false),
                icon: const Icon(Icons.event_rounded, size: 18),
                label: Text(
                  _selesai == null ? 'Tanggal selesai' : _fmt(_selesai!),
                ),
              ),
              if (_mulai != null &&
                  _selesai != null &&
                  _selesai!.isBefore(_mulai!))
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'Tanggal selesai tidak boleh sebelum tanggal mulai.',
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _keterangan,
                maxLines: 3,
                maxLength: 2000,
                decoration: const InputDecoration(labelText: 'Keterangan'),
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Keterangan wajib (min 3 karakter).'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Kirim'),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

/// AppBar action: `+ Ajukan Izin`.
class PengajuanIzinAction extends ConsumerWidget {
  const PengajuanIzinAction({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: TextButton.icon(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (c) => PengajuanIzinForm(
            onSubmitted: () =>
                ref.read(pengajuanIzinProvider.notifier).refresh(),
          ),
        ),
        icon: const Icon(Icons.add_rounded, size: 16),
        label: const Text('+ Ajukan Izin'),
      ),
    );
  }
}
