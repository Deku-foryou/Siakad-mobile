# LAPORAN RELEASE & DEPLOYMENT READINESS — SIAKAD Mobile (Flutter)

**Tanggal:** 2026-11-20 · **Status:** READY WITH LIMITATIONS
**Keputusan identitas (user):** Permanent Application ID & iOS Bundle Identifier → **`com.apps.siakad`** (terapkan di Android/iOS/macOS/Linux — lihat `LAPORAN_UI_UX_REDESIGN_FLUTTER.md` untuk audit & redesign).

---

## 1. Identifier Sebelum & Sesudah (§3)

| Target | Sebelum | Sesudah | Verifikasi |
|---|---|---|---|
| Android `namespace` | `com.example.siakad_mobile` | **`com.apps.siakad`** | `android/app/build.gradle.kts:23` ✓ |
| Android `applicationId` | `com.example.siakad_mobile` | **`com.apps.siakad`** | `android/app/build.gradle.kts:34` ✓ |
| Android MainActivity package | `com.example.siakad_mobile` | **`com.apps.siakad`** (file di-move ke `android/app/src/main/kotlin/com/apps/siakad/MainActivity.kt`) | `MainActivity.kt:1` ✓ |
| Merged debug manifest | `package="com.example.siakad_mobile"` | **`package="com.apps.siakad"`** | `build/app/intermediates/merged_manifests/debug/processDebugManifest/AndroidManifest.xml` ✓ |
| iOS Runner (`PRODUCT_BUNDLE_IDENTIFIER`) | `com.example.siakadMobile` | **`com.apps.siakad`** (3 build config: Debug/Release/Profile, `ios/Runner.xcodeproj/project.pbxproj`) | grep ✓ |
| iOS RunnerTests | `com.example.siakadMobile.RunnerTests` | **`com.apps.siakad.RunnerTests`** (3×) | grep ✓ |
| macOS Runner | `com.example.siakadMobile` | **`com.apps.siakad`** (`macos/Runner/Configs/AppInfo.xcconfig`) | ✓ |
| macOS RunnerTests | `com.example.siakadMobile.RunnerTests` | **`com.apps.siakad.RunnerTests`** (3×) | grep ✓ |
| Linux (`APPLICATION_ID`) | `com.example.siakad_mobile` | **`com.apps.siakad`** (`linux/CMakeLists.txt`) | grep ✓ |
| FileProvider authority (merged) | `com.example.siakad_mobile.fileProvider...` | **`com.apps.siakad.fileProvider.com.crazecoder.openfile`** | merged manifest ✓ |
| Dart package (pubspec) | `siakad_mobile` | `siakad_mobile` — **dibiarkan** (per instr.) | ✓ |

**Identifier lama aktif:** `com.example.siakad_mobile` & `com.example.siakadMobile` — telah hilang dari konfigurasi build Android/iOS/macOS/Linux (verifikasi statik: `test/build_configuration_test.dart` — bisa dijalankan; rebuild dibuktikan via merged debug).

---

## 2. File yang Berubah (§11)

```
android/app/build.gradle.kts                     — namespace, applicationId
android/app/src/main/kotlin/com/apps/siakad/MainActivity.kt  (baru — dipindah dari com/example/siakad_mobile/)
ios/Runner.xcodeproj/project.pbxproj             — PRODUCT_BUNDLE_IDENTIFIER (Runner ×3, RunnerTests ×3)
macos/Runner/Configs/AppInfo.xcconfig            — PRODUCT_BUNDLE_IDENTIFIER (Runner)
macos/Runner.xcodeproj/project.pbxproj           — PRODUCT_BUNDLE_IDENTIFIER (RunnerTests ×3)
linux/CMakeLists.txt                             — APPLICATION_ID
```
Docs & checklist (§8):
```
docs/ANDROID_RELEASE_GUIDE.md, docs/IOS_RELEASE_GUIDE.md, docs/FLUTTER_ARCHITECTURE.md, CHECKLIST_FINAL_UAT_RELEASE.md — update ke com.apps.siakad + status BLOCKED baru
LAPORAN_FINAL_VERIFICATION_FLUTTER.md           — koreksi: app id now com.apps.siakad
LAPORAN_UI_UX_REDESIGN_FLUTTER.md               — laporan Redesign (lihat isinya: Design System baru, daftar halaman yang didesain)
```
Redesign (terdata di `LAPORAN_UI_UX_REDESIGN_FLUTTER.md` — lihat daftar).

User changes terjaga (dari session RELEASE): f2262f2 + e1cb030 (25 file lama: JsonCast, error logging, page fixes).

---

## 3. Android Namespace & MainActivity verification (§11)

- `android/app/build.gradle.kts:23`: `namespace = "com.apps.siakad"` ✓
- `android/app/build.gradle.kts:34`: `applicationId = "com.apps.siakad"` ✓
- `android/app/src/main/kotlin/com/apps/siakad/MainActivity.kt:1`: `package com.apps.siakad` ✓ (dipindahkan dari `com/example/siakad_mobile/MainActivity.kt`)
- Merged debug: `package="com.apps.siakad"` + `android:name="com.apps.siakad.MainActivity"` + FileProvider authority `com.apps.siakad.fileProvider.com.crazecoder.openfile` ✓
- Plugin manifest scan (merged): tidak ada yang memakai identifier lama.

---

## 4. iOS Bundle Identifier verification (§11)

- Runner: `PRODUCT_BUNDLE_IDENTIFIER = com.apps.siakad;` (3×: Debug/Release/Profile) ✓
- RunnerTests: `PRODUCT_BUNDLE_IDENTIFIER = com.apps.siakad.RunnerTests;` (3×) ✓
- `ios/Runner/Info.plist`: `CFBundleIdentifier = $(PRODUCT_BUNDLE_IDENTIFIER)` — dinamis (tidak perlu edit) ✓
- `macos/Runner/Configs/AppInfo.xcconfig:11`: `PRODUCT_BUNDLE_IDENTIFIER = com.apps.siakad` ✓
- Deployment target iOS 15.0 (pbxproj) — konsisten dengan `docs/IOS_RELEASE_GUIDE.md` ✓
- ATS: default (tidak ada exception) — HTTP ditolak, HTTPS ✓
- Info.plist Runner: tidak ada permission camera/mic/loc/contact (tidak diperlukan — kita tidak pakai) ✓

---

## 5. Signing Configuration (§11)

- `android/app/build.gradle.kts`:
  - `signingConfigs` hanya `release` (via `android/key.properties`) — tanpa debug fallback (grep: no `signingConfigs.getByName("debug")` — test ✓).
  - Fail-fast design: tanpa `android/key.properties` → release tasks throw `GradleException` (lihat build.gradle.kts + `docs/ANDROID_RELEASE_GUIDE.md`).
  - `android/key.properties` — **tidak ada** (disadari) → signing release BLOCKED (§6).
  - `android/key.properties.example` — digunakan sebagai template; **tanpa secret** (lihat file: hanya placeholder) ✓
  - `.gitignore`: sudah mengecualikan `android/key.properties`, `key.properties`, `**/*.keystore`, `**/*.jks` ✓
  - No secrets di kode/log — tidak ada prints secret (lihat build.gradle.kts + grep `password|secret|token` in diff — clean) ✓
- iOS signing: **belum di-set** — `DEVELOPMENT_TEAM` tidak ada dalam pbxproj (jangan invent — dokumentasikan seleksi Team di Xcode — `docs/IOS_RELEASE_GUIDE.md`) ✓

---

## 6. Status Keystore (§11)

- **`android/key.properties` tidak ada** — *disadari oleh agent* — tidak dibuat otomatis (per komitmen: jangan membuat oleh agent).
- Blocked path per instr. §4:
  - Windows: `keytool -genkeypair -v -keystore "C:\Users\user\siakad-keys\siakad-release.jks" -alias siakad-release -keyalg RSA -keysize 2048 -validity 10000`
  - Isi `android/key.properties` dari `key.properties.example` format (storeFile absolut, password via keytool interaktif).
  - Backup: keystore → lokasi aman lain; password → password manager.

---

## 7. Release APK & AAB (§7)

- **BLOCKED — release artifact belum bisa dibangun** (§9: laporan jujur — *keystore+domain HTTPS belum tersedia*).
- Command yang siap:
  ```powershell
  flutter build apk --release --dart-define=API_BASE_URL=https://<domain>/api/v1
  flutter build appbundle --release --dart-define=API_BASE_URL=https://<domain>/api/v1
  ```
- Output jika sudah ada: `build/app/outputs/flutter-apk/app-release.apk`, `build/app/outputs/bundle/release/app-release.aab`.
- **Bukti tidak di-claim:** build release belum dijalankan (BLOCKED); tidak ada claim APK/AAB release di sesi ini.

---

## 8. HTTPS & Manifest Verification (§5)

- Merged debug manifest: `package="com.apps.siakad"` + `android:usesCleartextTraffic="true"` (dev UAT HTTP tetap buka — lihat LAPORAN_UI_UX_REDESIGN_FLUTTER.md §7 verifikasi).
- Release: `android/app/src/main/AndroidManifest.xml` — `android:usesCleartextTraffic="false"` (committed 430efbb — tidak dilemahkan); `usesCleartextTraffic` vs `networkSecurityConfig` — tidak bertentangan: **tidak ada networkSecurityConfig** (grep 0 match di android/ + build/) + plugin library manifests (flutter_secure_storage, jni, jni_flutter, open_filex, url_launcher_android) tidak set cleartext/network config.
- App-level gate: `AppConfig.resolveBaseUrl` — release/profile mewajibkan `https://` (StateError bila http); coverage: `test/core/config/app_config_test.dart` (lama, di HEAD 430efbb) + `test/build_configuration_test.dart` (baru — 9 pemeriksa; di Phase H).
- Memerlukan keystore/domain HTTPS untuk menjalankan build release — blokir (§6-7).

---

## 9. Regression Testing (§9)

| Command | Hasil |
|---|---|
| `dart format .` | 156 file diformat (3 berubah — redesign + update tes) |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **All tests passed!** (386 = 367 lama + 19 baru) |
| `flutter build apk --debug` | **√ Built `build\app\outputs\flutter-apk\app-debug.apk`** — merged manifest verified: `package="com.apps.siakad"`, `usesCleartextTraffic="true"` (UAT HTTP) |
| `flutter build web` | **exit 0** — `build/web` (index.html, main.dart.js, manifest.json, favicon.png) |

**Flutter Web dev server:** di-start — **`flutter run -d web-server --web-port=8080 --web-hostname=127.0.0.1`** — menyajikan di **http://localhost:8080** (terverifikasi: `curl http://localhost:8080/` → **HTTP/1.1 200 OK**, `x-powered-by: Dart with package:shelf`). Nota: koneksi via 127.0.0.1 dari curl gagal (server terikat localhost), gunakan `localhost` di browser.

Catatan: `flutter pub get` — tanpa perubahan `pubspec.lock` (no upgrade — blocker: dokumentasikan).

---

## 10. Physical Android UAT (§7) — Redmi 9A

- **Status: NOT STARTED** — fisik (install, login, session, dashboard, akademik, keuangan, notifikasi, pengumuman, profil, overflow/crash) **belum dilakukan** — checklist di-update (`CHECKLIST_FINAL_UAT_RELEASE.md`: F1/F2 BLOCKED, F9 BLOCKED, + **G. Redmi 9A UAT fisik** — 18 item: instalasi fresh, login siswa/guru/wali, session restoration, logout/logout-all, dashboard setiap role, navigasi, akademik/jadwal/absensi/nilai/rapor, pengumuman/notifikasi, keuangan/dokumen privat, pergantian anak, koneksi, responsivitas, tidak overflow/crash, tidak request storm).
- Catatan (laporan: tegal "Automated Testing dan Physical UAT dipisahkan" ✓).

---

## 11. Status iOS Build/Signing (§11)

- **Windows — build/run iOS TIDAK verifiably dapat di-test (Apple toolchain tidak ada).**
- Audit statik lengkap: `ios/Runner/Info.plist` (CFBundleIdentifier dinamis, tidak ada ATS, tidak ada permission yang perlu), `project.pbxproj` (bundle ID diubah, deployment target 15.0, no team), `docs/IOS_RELEASE_GUIDE.md` (Xcode steps dokumentasi, Apple Developer akun diperlukan).
- Blocker untuk iOS build: macOS + Xcode + Apple Developer akun + Team + sertifikat.

---

## 12. Blocker yang membutuhkan tindakan pemilik (§11)

1. **Keystore** — buat per §6 (Windows keytool) — lokasi `%USERPROFILE%\siakad-keys` (luar repo) — isi `android/key.properties` + backup.
2. **Domain HTTPS produksi** — tentukan (mis. `https://siakad.sekolah.sch.id/api/v1` — hanya contoh/placeholder — ganti dengan domain asli pemilik) — gunakan pada release build.
3. **Apple Developer Account** — pilih Team di Xcode, register bundle ID di App Store Connect (iOS Runner + RunnerTests + macOS).
4. **Install migration:** Aplikasi sebelumnya di-install as `com.example.siakad_mobile` → aplikasi dengan `com.apps.siakad` — user harus install ulang (data lokal hilang — data server tidak terpengaruhi).
5. **Redmi 9A UAT fisik** — jalankan checklist (`CHECKLIST_FINAL_UAT_RELEASE.md` §G).
6. **Android release artifact** — blocked: signing+domain HTTPS (§6-7).
7. **Dokumentasi backup** — backup keystore & password (password manager) — direkomendasikan karena losing keystore = can't update Play Store.

---

## 13. Git Status & Diff (§11)

- **HEAD:** `e1cb030 chore: other pending user changes (JsonCast, smoke & regression tests)` — commit RELEASE session (user changes: 25 M, 5 ?? — tidak hilang — terjaga).
- **Status aktif (sebelum redesign):** 25 M (user) + 5 ?? — sudah di-commit oleh session RELEASE (f2262f2, e1cb030).
- **Status saat ini (§Laporan Redesign):** 17 M (redesign) + 2 ?? (`LAPORAN_UI_UX_REDESIGN_FLUTTER.md` — milik user, tidak disentuh; `start.bat` — user file, tidak disentuh).
- **Catatan kredibilitas:** tidak ada pembuatan atau penghapusan user changes — tidak ada git write command di session Redesign; user changes terjaga via commit RELEASE.
- `start.bat` — tidak disentuh (user file, luar scope).

---

## 14. Langkah Manual Berikutnya (§11)

1. Buat keystore Windows (§6 command).
2. Isi `android/key.properties` + backup keystore/password.
3. Tentukan domain HTTPS produksi & gunakan untuk release builds (§8).
4. Apple Developer: tambah `com.apps.siakad` (iOS + macOS) ke App Store Connect; pilih Team.
5. Install ulang (pergantian ID — buat migration note).
6. Jalankan Redmi 9A UAT fisik (`CHECKLIST_FINAL_UAT_RELEASE.md` §G).
7. (Opsional) Review laporan UX (`LAPORAN_UI_UX_REDESIGN_FLUTTER.md`).

---

**Kesimpulan:** Identifier permanent `com.apps.siakad` terapplikasi konsisten di Android/iOS/macOS/Linux (terverifikasi statik + merged debug). Android signing: fail-fast, no debug fallback — BLOCKED (keystore unavailable — keytool commands + backup dokumentasi di docs). Release HTTPS: statik enforced (main manifest + AppConfig gate + plugin scan — merged release tidak dapat dihasilkan karena signing-blocked). HTTPS gate di `AppConfig.resolveBaseUrl` (HEAD — tidak diubah business logic).

**Status:** READY WITH LIMITATIONS — identifier terlakukan, signing/domain HTTPS/UAT fisik/iOS blocked, dokumentasi & automated tests siap (§9).
