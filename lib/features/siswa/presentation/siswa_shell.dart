import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_spacing.dart';

import '../application/siswa_providers.dart';
import '../application/siswa_tab_index.dart';
import 'akademik/siswa_akademik_page.dart';
import 'beranda/siswa_dashboard_page.dart';
import 'keuangan/siswa_keuangan_page.dart';
import 'profil/siswa_profil_page.dart';

/// Shell utama siswa: school header + bottom navigation icon-only.
///
/// Tab dipertahankan hidup via IndexedStack agar state/scroll tidak hilang.
/// Sub-halaman dibuka via router (menutupi shell).
class SiswaShell extends ConsumerStatefulWidget {
  const SiswaShell({super.key});

  @override
  ConsumerState<SiswaShell> createState() => _SiswaShellState();
}

class _SiswaShellState extends ConsumerState<SiswaShell> {
  /// Tab yang sudah pernah dibuka. OPTIMIZED (lazy): tab yang belum pernah
  /// dibuka TIDAK dibangun (tidak memicu request data); setelah dibuka,
  /// tetap hidup di `IndexedStack` agar state/scroll tidak hilang.
  final Set<int> _visitedTabs = {0};

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(siswaTabIndexProvider);
    final unread = ref.watch(unreadCountProvider).value ?? 0;

    // Tandai tab aktif sebagai sudah dikunjungi.
    _visitedTabs.add(index);

    const tabs = <Widget>[
      SiswaDashboardPage(),
      SiswaAkademikPage(),
      SiswaKeuanganPage(),
      SiswaProfilPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.md,
        title: const _SchoolHeader(),
        actions: [
          Badge(
            label: Text(unread > 99 ? '99+' : '$unread'),
            isLabelVisible: unread > 0,
            child: IconButton(
              tooltip: unread > 0
                  ? 'Notifikasi, $unread belum dibaca'
                  : 'Notifikasi',
              icon: const Icon(Icons.notifications_none_rounded),
              onPressed: () => context.push('/siswa/notifikasi'),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: IndexedStack(
        index: index,
        children: [
          for (var i = 0; i < tabs.length; i++)
            if (_visitedTabs.contains(i)) tabs[i] else const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        // Label visual disembunyikan, tetapi `label` tetap ada di widget tree
        // sehingga semantics/tooltip tiap destinasi tetap terbaca screen reader.
        labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
        selectedIndex: index,
        onDestinationSelected: (i) =>
            ref.read(siswaTabIndexProvider.notifier).set(i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
            tooltip: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school_rounded),
            label: 'Akademik',
            tooltip: 'Akademik',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Keuangan',
            tooltip: 'Keuangan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
            tooltip: 'Profil',
          ),
        ],
      ),
    );
  }
}

/// Header branding sekolah (satu baris, aman sampai lebar 360dp).
///
/// Logo berukuran tetap, teks memakai [Expanded] + `maxLines: 1` + ellipsis
/// agar tidak pernah menabrak tombol notifikasi di sisi kanan.
class _SchoolHeader extends StatelessWidget {
  const _SchoolHeader();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Image.asset(
          'public/ubhi.webp',
          width: 28,
          height: 28,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Universitas Bhinneka PGRI',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
              Text(
                'Sistem Informasi Akademik',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 10.5,
                  height: 1.2,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
