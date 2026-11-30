import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:siakad_mobile/app/theme/app_theme.dart';
import 'package:siakad_mobile/features/siswa/application/siswa_providers.dart';
import 'package:siakad_mobile/features/siswa/data/models/beranda.dart';
import 'package:siakad_mobile/features/siswa/data/models/keuangan.dart';
import 'package:siakad_mobile/features/siswa/presentation/beranda/siswa_dashboard_page.dart';

/// Viewport uji UI/UX-19 (logical pixels, devicePixelRatio 1).
const _viewports = <Size>[Size(360, 800), Size(393, 852), Size(430, 932)];

const _beranda = BerandaSiswa(
  nama: 'Siswa Uji',
  nis: 'NIS001',
  status: 'aktif',
  akunUsername: 'siswa01',
  konteks: KonteksAkademik(
    valid: true,
    tahunAjaranNama: 'TA-2026/2027',
    semesterNama: 'Ganjil',
  ),
  kelas: [KelasAktif(id: 99, nama: 'X-IPA-1')],
  namaHari: 'Selasa',
);

const _ringkasan = RingkasanKeuangan(
  totalKewajiban: 0,
  totalDibayar: 0,
  sisaKewajiban: 0,
  saldo: 0,
);

/// Nama-nama fitur yang harus tampil utuh.
const _fiturTitles = [
  'Jadwal',
  'Absensi',
  'Nilai',
  'Rapor',
  'Pengumuman',
  'Notifikasi',
];

Future<void> _pumpDashboard(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) =>
            const Scaffold(body: SafeArea(child: SiswaDashboardPage())),
      ),
      GoRoute(
        path: '/siswa/:page',
        builder: (context, state) =>
            Scaffold(body: Center(child: Text('PAGE ${state.path}'))),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        berandaProvider.overrideWith((ref) async => _beranda),
        ringkasanProvider.overrideWith((ref) async => _ringkasan),
        unreadCountProvider.overrideWith((ref) async => 0),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

/// Rect outer card (Material) untuk kartu fitur dengan judul [title].
Rect _cardRect(WidgetTester tester, String title) {
  final card = find
      .ancestor(of: find.text(title), matching: find.byType(Material))
      .first;
  return tester.getRect(card);
}

void main() {
  for (final size in _viewports) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets(
      'outer card persegi 84-88px, 3x2, rapat, no overflow @ $label',
      (tester) async {
        await _pumpDashboard(tester, size);

        // Tidak ada exception render (overflow dll.).
        expect(tester.takeException(), isNull);

        final grid = find.byType(GridView);
        expect(grid, findsOneWidget);

        // Seluruh fitur tampil.
        for (final title in _fiturTitles) {
          expect(find.text(title), findsOneWidget, reason: title);
        }

        // Kumpulkan rect semua outer card.
        final rects = [
          for (final title in _fiturTitles) _cardRect(tester, title),
        ];

        // Persegi 1:1, ukuran 84-88 logical px, dimensi seragam.
        for (final r in rects) {
          expect(r.width, inInclusiveRange(84, 88), reason: '$r @ $label');
          expect(r.height, inInclusiveRange(84, 88), reason: '$r @ $label');
          expect(r.width, r.height, reason: 'persegi 1:1 @ $label');
          expect(r.height, rects.first.height, reason: 'seragam @ $label');
          expect(r.width, rects.first.width, reason: 'seragam @ $label');
        }

        // Grid 3 kolom × 2 baris.
        final sorted = [...rects]
          ..sort(
            (a, b) => a.top == b.top
                ? a.left.compareTo(b.left)
                : a.top.compareTo(b.top),
          );
        final firstTop = sorted.first.top;
        final firstRow = sorted.where((r) => r.top == firstTop).toList();
        expect(firstRow.length, 3, reason: 'tiga kolom @ $label');
        final rows = sorted.map((r) => r.top).toSet();
        expect(rows.length, 2, reason: 'dua baris @ $label');

        // Jarak horizontal & vertikal antarkartu 10-12 px.
        final hGap = sorted[1].left - sorted[0].right;
        expect(hGap, inInclusiveRange(10, 12), reason: 'hGap=$hGap @ $label');
        final vGap = sorted[3].top - sorted[0].bottom;
        expect(vGap, inInclusiveRange(10, 12), reason: 'vGap=$vGap @ $label');

        // Kartu tidak memenuhi seluruh lebar cell (card < stride/cell).
        final stride = sorted[1].left - sorted[0].left;
        expect(sorted.first.width, lessThan(stride - 0.5));

        // Nama fitur utuh di dalam card (tidak terpotong/keluar).
        for (var i = 0; i < _fiturTitles.length; i++) {
          final titleRect = tester.getRect(find.text(_fiturTitles[i]));
          final card = rects[i];
          expect(titleRect.left, greaterThanOrEqualTo(card.left - 0.5));
          expect(titleRect.right, lessThanOrEqualTo(card.right + 0.5));
          expect(titleRect.top, greaterThanOrEqualTo(card.top - 0.5));
          expect(titleRect.bottom, lessThanOrEqualTo(card.bottom + 0.5));
        }

        // Container ikon 28x28; ikon 16-17; label 11-12.
        final grid2 = find.byType(GridView);
        final icons = tester
            .widgetList<Icon>(
              find.descendant(of: grid2, matching: find.byType(Icon)),
            )
            .toList();
        expect(icons.length, _fiturTitles.length);
        for (final icon in icons) {
          expect(icon.size, inInclusiveRange(16, 17));
        }
        final texts = tester
            .widgetList<Text>(
              find.descendant(of: grid2, matching: find.byType(Text)),
            )
            .toList();
        expect(texts.length, _fiturTitles.length);
        for (final t in texts) {
          expect(t.style?.fontSize, inInclusiveRange(11, 12));
        }
      },
    );

    testWidgets('seluruh card clickable @ $label', (tester) async {
      await _pumpDashboard(tester, size);

      // Semua InkWell punya onTap.
      final inkWells = tester
          .widgetList<InkWell>(
            find.descendant(
              of: find.byType(GridView),
              matching: find.byType(InkWell),
            ),
          )
          .toList();
      expect(inkWells.length, _fiturTitles.length);
      for (final w in inkWells) {
        expect(w.onTap, isNotNull);
      }

      // Tap di AREA KOSONG kartu (bukan di ikon/teks) tetap memicu navigasi.
      final rect = _cardRect(tester, 'Nilai');
      await tester.tapAt(rect.center);
      await tester.pumpAndSettle();
      expect(find.textContaining('PAGE'), findsOneWidget);
    });
  }
}
