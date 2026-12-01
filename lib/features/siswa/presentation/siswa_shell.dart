import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/widgets/app_bottom_navigation.dart';
import '../../../app/widgets/school_header.dart';

import '../application/siswa_providers.dart';
import '../application/siswa_tab_index.dart';
import 'akademik/siswa_akademik_page.dart';
import 'beranda/siswa_dashboard_page.dart';
import 'keuangan/siswa_keuangan_page.dart';
import 'profil/siswa_profil_page.dart';

/// Shell utama siswa: school header + floating bottom navigation.
///
/// Tab dipertahankan hidup via IndexedStack agar state/scroll tidak hilang.
/// Sub-halaman dibuka via router (menutupi shell).
class SiswaShell extends ConsumerStatefulWidget {
  const SiswaShell({super.key});

  @override
  ConsumerState<SiswaShell> createState() => _SiswaShellState();
}

class _SiswaShellState extends ConsumerState<SiswaShell> {
  /// Tab yang sudah pernah dibuka (lazy) agar request tidak dimulai sebelum
  /// pengguna membuka tab; setelah dibuka tetap hidup di `IndexedStack`.
  final Set<int> _visitedTabs = {0};

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(siswaTabIndexProvider);
    final unread = ref.watch(unreadCountProvider).value ?? 0;

    _visitedTabs.add(index);

    const tabs = <Widget>[
      SiswaDashboardPage(),
      SiswaAkademikPage(),
      SiswaKeuanganPage(),
      SiswaProfilPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: AppSpacing.gutter,
        title: const SchoolHeader(),
        actionsPadding: const EdgeInsets.only(right: AppSpacing.xs),
        actions: [
          Badge(
            label: Text(unread > 99 ? '99+' : '$unread'),
            isLabelVisible: unread > 0,
            child: IconButton(
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouch,
                minHeight: AppSpacing.minTouch,
              ),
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
      bottomNavigationBar: AppBottomNavigation(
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
