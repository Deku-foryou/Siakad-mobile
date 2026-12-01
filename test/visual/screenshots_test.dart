import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siakad_mobile/app/app.dart';
import 'package:siakad_mobile/app/router/app_router.dart';
import 'package:siakad_mobile/features/siswa/application/siswa_tab_index.dart';
import 'package:siakad_mobile/core/config/app_config.dart';
import 'package:siakad_mobile/core/network/dio_client.dart';
import 'package:siakad_mobile/core/storage/secure_storage_service.dart';
import 'package:siakad_mobile/shared/providers/core_providers.dart';

import '../fakes/fake_secure_key_value_store.dart';
import '../fakes/harness.dart';
import '../fakes/path_adapter.dart';

/// Visual verification (bukan CI): render layar representatif dengan font
/// Roboto + Material Icons, simpan PNG untuk inspeksi manual.
///
/// Jalankan:
///   flutter test test/visual/screenshots_test.dart --update-goldens
const String _flutterSdkRoot = 'C:\\src\\flutter';
const String _materialFonts =
    '$_flutterSdkRoot\\bin\\cache\\artifacts\\material_fonts';

Future<void> _loadFonts() async {
  Future<ByteData> bytes(String path) async {
    final data = await File(path).readAsBytes();
    return ByteData.view(Uint8List.fromList(data).buffer);
  }

  await (FontLoader('Roboto')
        ..addFont(bytes('$_materialFonts\\roboto-regular.ttf'))
        ..addFont(bytes('$_materialFonts\\roboto-bold.ttf')))
      .load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(bytes('$_materialFonts\\materialicons-regular.otf'))).load();
}

Future<void> _pumpRole(
  WidgetTester tester,
  String role, {
  required Size size,
  double textScale = 1.0,
}) async {
  final store = FakeSecureKeyValueStore();
  await SecureStorageService(store).saveToken('1|token$role');
  final adapter = PathAdapter(
    overrides: {'/auth/me': (200, meSuccessBody(role: role))},
  );
  const config = AppConfig(apiBaseUrl: 'http://test.local/api/v1');
  final storage = SecureStorageService(store);

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.view.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        secureKeyValueStoreProvider.overrideWithValue(store),
        dioProvider.overrideWithValue(
          createDio(config, storage)..httpClientAdapter = adapter,
        ),
      ],
      child: const SiakadApp(),
    ),
  );
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

ProviderContainer _containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(SiakadApp)));

Future<void> _go(WidgetTester tester, String location) async {
  _containerOf(tester).read(routerProvider).go(location);
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> _snap(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('screenshots/$name.png'),
  );
}

void main() {
  setUpAll(_loadFonts);

  const phone = Size(393, 852);
  const smallPhone = Size(320, 568);

  // ------------------------------- Siswa -------------------------------
  testWidgets('siswa dashboard', (tester) async {
    await _pumpRole(tester, 'siswa', size: phone);
    await _snap(tester, 'siswa_dashboard');
  });

  testWidgets('siswa akademik', (tester) async {
    await _pumpRole(tester, 'siswa', size: phone);
    _containerOf(tester).read(siswaTabIndexProvider.notifier).set(1);
    await tester.pump();
    await _snap(tester, 'siswa_akademik');
  });

  testWidgets('siswa keuangan', (tester) async {
    await _pumpRole(tester, 'siswa', size: phone);
    await _go(tester, '/siswa');
    _containerOf(tester).read(siswaTabIndexProvider.notifier).set(2);
    await tester.pump();
    await _snap(tester, 'siswa_keuangan');
  });

  // ------------------------------- Siswa header + menu (refinement) -------
  for (final size in [
    const Size(360, 800),
    const Size(393, 852),
    const Size(430, 932),
  ]) {
    testWidgets(
      'siswa header quickmenu ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        await _pumpRole(tester, 'siswa', size: size);
        await _snap(
          tester,
          'siswa_header_quickmenu_${size.width.toInt()}x${size.height.toInt()}',
        );
      },
    );
  }
  // ------------------------------- Guru -------------------------------
  testWidgets('guru dashboard', (tester) async {
    await _pumpRole(tester, 'guru', size: phone);
    await _snap(tester, 'guru_dashboard');
  });

  testWidgets('guru absensi', (tester) async {
    await _pumpRole(tester, 'guru', size: phone);
    await _go(tester, '/guru');
    await tester.pump();
    // pindah ke tab Absensi
    await tester.tap(find.byIcon(Icons.fact_check_outlined));
    await tester.pumpAndSettle();
    await _snap(tester, 'guru_absensi');
  });

  testWidgets('guru penilaian', (tester) async {
    await _pumpRole(tester, 'guru', size: phone);
    await tester.tap(find.byIcon(Icons.grade_outlined));
    await tester.pumpAndSettle();
    await _snap(tester, 'guru_penilaian');
  });

  // ------------------------------- Wali -------------------------------
  testWidgets('wali dashboard', (tester) async {
    await _pumpRole(tester, 'wali', size: phone);
    await _snap(tester, 'wali_dashboard');
  });

  testWidgets('wali keuangan', (tester) async {
    await _pumpRole(tester, 'wali', size: phone);
    await tester.tap(find.byIcon(Icons.account_balance_wallet_outlined));
    await tester.pumpAndSettle();
    await _snap(tester, 'wali_keuangan');
  });

  // ------------------------------- Navigation / responsif -----------------
  testWidgets('navigation siswa', (tester) async {
    await _pumpRole(tester, 'siswa', size: phone);
    await _snap(tester, 'nav_siswa');
  });

  testWidgets('navigation guru', (tester) async {
    await _pumpRole(tester, 'guru', size: phone);
    await _snap(tester, 'nav_guru');
  });

  testWidgets('navigation wali', (tester) async {
    await _pumpRole(tester, 'wali', size: phone);
    await _snap(tester, 'nav_wali');
  });

  testWidgets('layar kecil 320x568', (tester) async {
    await _pumpRole(tester, 'siswa', size: smallPhone);
    await _snap(tester, 'small_screen_siswa');
  });

  testWidgets('text scale 2.0', (tester) async {
    await _pumpRole(tester, 'siswa', size: phone, textScale: 2.0);
    await _snap(tester, 'textscale2_siswa');
  });

  testWidgets('wali akademik', (tester) async {
    await _pumpRole(tester, 'wali', size: phone);
    await _go(tester, '/wali/anak/201');
    await _snap(tester, 'wali_anak_detail');
  });
}
