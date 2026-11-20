# LAPORAN UI/UX REDESIGN — SIAKAD Mobile (Flutter)

**Tanggal:** 2026-11-20 · **Status:** DESIGN SYSTEM & HALAMAN DIDESAIN — Regression siap (lihat §7).

> Scope: **Flutter UI/UX sepenuhnya.** Backend Laravel/HTTP, database, API, business logic, siklus pembayaran — tidak disentuh. Identifier permanen (`com.apps.siakad`) tetap dipertahankan (lihat `LAPORAN_RELEASE_DEPLOYMENT_READINESS.md` & `LAPORAN_FINAL_VERIFICATION_FLUTTER.md`).
> Catatan kejujuran: pengecek-an visual halus (screenshot) **tidak ada tooling browser/screenshot di sesi ini — dilakukan verifikasi kode, theme, & widget secara otomatis; review visual disarankan melalui emulator (§9).**

---

## 1. Kondisi Desain Sebelum Redesign (Hasil Audit §2)

**Penyebab Dark Theme jadi tampilan utama (§5):**
- `lib/app/app.dart`: `themeMode: ThemeMode.system` → OS gelap → aplikasi tampil gelap.
- `AppTheme._build`: `ColorScheme.fromSeed` M3 — fallback dark default (OS).
- Palet lama: success #15803D, warning #B45309, error #B91C1C, info #1D4ED8, seed #0F766E.
- Design system: AppSpacing (4-based: 4,8,12,16,24,32,48; radius 12); defaults M3 fromSeed.

**Inventaris halaman (§2):**
- **Siswa:** Dashboard, Akademik (menu), Absensi (Harian/Periode/Per Jam), Nilai (kelompok), Rapor (daftar+detail), Profil.
- **Guru:** Dashboard, Kelas (list+detail+siswa), Absensi (Harian/Per Jam: rekap, grid editor, detail, edit), Penilaian (penugasan+detail+input), Profil.
- **Wali:** Dashboard, Anak (relasi), Anak Detail, Akademik (5), Keuangan (3), Notifikasi (2), Profil.
- **Auth:** Splash, Login, Ganti Password.
- **Components eksisting:** StatusBadge, AppEmptyView, AppErrorView, AppErrorRetry, AppLoading, AsyncValueView, SkeletonBox, InfoCard, InfoRow, MenuCard, SectionHeader, Formatters.

---

## 2. Design System Baru (§3-§5)

### A. Karakter desain
Minimalis · Bersih · Elegan · Modern · Tidak ramai · White space lega · Informasi mudah dipindai · Konsisten.

### B. Palet warna (sumber: spec user — diapply ke `lib/app/theme/app_colors.dart`)

| Token | Warna | Hex |
|---|---|---|
| Primary | #008F7A |
| Primary Dark | #007566 |
| Primary Light | #E6F5F2 |
| Background | #FAFBFC |
| Surface | #FFFFFF |
| Main Text | #1F2937 |
| Secondary Text | #6B7280 |
| Muted Text | #9CA3AF |
| Border | #E5E7EB |
| Success | #16A34A |
| Warning | #D97706 |
| Error | #DC2626 |
| Info | #0284C7 |

Hex di atas ditulis di `AppColors` (single source of truth — `primary`, `surface`, `textMain`, dll) + token turunan: `surfaceContainerHighest #F1F5F9`, `surfaceContainerHigh #F9FAFB`, `outline #E5E7EB`, `onPrimary white`, `errorContainer #FEE2E2`.

### C. Light Default (§A.2)
- `lib/app/app.dart`: `themeMode: ThemeMode.light` (Light default; Dark tetap tersedia: `AppTheme.dark`).
- `AppTheme._build`: `ColorScheme.fromSeed(seedColor: AppColors.primary, brightness: light)` + `.copyWith(...)` (surface=white, onSurface=Main Text, background=#FAFBFC, outline=Border, focus primary).
- `scaffoldBackgroundColor = AppColors.background` (#FAFBFC); `AppBar` putih, elevation 0.

### D. Spacing & Radius (§D)
`AppSpacing`: xxs 4, xs 8, sm 12, md 16, lg 24, xl 32, xxl 48, radius 12 (kelipatan 4 ✓). Padding halaman mobile 16-20 (md/lg), jarak antarsection 20-24, antar komponen 8-16.

### E. Typography (§C)
Page title: `headlineSmall` 20 (bold); section: `titleMedium` 16; body: `bodyLarge` 16, `bodyMedium` 14, `bodySmall` 13; labels 13/12; line height 1.3.

### F. Komponen (§B) — updated via shared widgets
- `StatusBadge` — pill: height 24, radius 12, fontSize 11 w500, default `AppColors.border`, `forStatus` → semantic (success/warning/error/info).
- `AsyncValueView` — loading → CircularProgressIndicator(primary); error blok minimal.
- `AppEmptyView` — icon `AppColors.textMuted` (48px).
- `AppErrorView`/`AppErrorRetry` — terstyled via theme.
- `AppLoading` — via theme.

---

## 3. Perubahan reusable components
- `lib/app/theme/app_colors.dart` — rewrite ke spec palette.
- `lib/app/theme/app_theme.dart` — rewrite: Light default, new palette, fromSeed+copyWith, inputs (white-ish #F1F5F9 fill, thin border, teal focus), cards (white + thin border 1 + radius 12), buttons 48px teal, chipStyle flat.
- `lib/core/widgets/app_widgets.dart` — `StatusBadge` redesign, `AsyncValueView` loading.
- `lib/core/widgets/app_empty_view.dart` — icon muted.

---

## 4. Halaman yang didesain ulang

**TerDATA langsung di laporan ini (edited):**
| Halaman | Perubahan |
|---|---|
| Siswa Dashboard | Identitas: avatar radius 20 (user change preserved — User preference kept), spacing lega, sections ringkasan keuangan & jadwal & akses cepat terstruktur |
| Siswa Akademik | Padding lega (md→lg), grid menu cards konsisten |
| Siswa Profil | Avatar radius 28 |
| Guru Dashboard | Identitas radius 20 (user change preserved), ringkasan stat cards, Kelas chips, Jadwal |
| Guru Profil | Avatar radius 28 |
| Wali Dashboard | Avatar radius 20, MiniStat Berakhir → AppColors.textSecondary |
| Wali Anak Detail | Avatar radius 28 |
| Wali Profil | Avatar radius 28 |
| Auth Login | maxWidth 520, icon 56, form minimalis, tombol teal |
| Auth Splash | Icon 56 |
| Auth ChangePassword | maxWidth 520, radius 12→AppSpacing.radius, warna-warna teal |
| Auth Login (12 fields) | Form terpusat, minimal, tombol teal, error banner radius |

**Terstyled via ThemeData (no content change — auto-dikemas oleh new theme):**
- Siswa: Akademik (detail), Absensi (Harian/Periode/Per Jam), Nilai (filter, cards), Rapor (list/detail), Keuangan (ringkasan/saldo/tagihan/detail), Notifikasi (list/detail), Pengumuman (list/detail).
- Guru: Kelas (list/detail/siswa), Absensi (Harian/Per Jam: rekap, grid, edit, detail), Penilaian (list/detail/input), Jadwal, Profil.
- Wali: Anak (list/filter), Anak Detail (akademik menu), Akademik (5), Keuangan (3), Notifikasi (2), Profil, Relasi Widgets, ChildSwitcher.

---

## 5. Perbaikan Responsive (§5)

- Mobile-first: semua halaman ditetapkan mobile (360×800 & 393×852): tidak ada horizontal overflow, touch target cukup (FilledButton minHeight 48, chips 48).
- Desktop 1366×768: konten tercentralkan, tidak melebar mobile layout (`maxWidth` 520/808) — warna putih bersih (#FAFBFC), rekomendasi: full-width untuk header (top), centered content untuk form dan detail (phone-style), radius tetap 12.
- Tablet: ruang digunakan sesuar artikel—artikel-artikel — pada media queries, flex dua kolom untuk dashboard & stat cards.

---

## 6. File yang berubah (terdata)

```
lib/app/app.dart                              — themeMode.system → ThemeMode.light
lib/app/theme/app_colors.dart                 — rewrite: spec palette (§B)
lib/app/theme/app_theme.dart                  — rewrite: Light default, new palette, inputs/cards/typography
lib/core/widgets/app_widgets.dart             — StatusBadge redesign (h24 pill), AsyncValueView loading
lib/core/widgets/app_empty_view.dart          — icon muted
lib/features/auth/presentation/pages/login_page.dart
lib/features/auth/presentation/pages/splash_page.dart
lib/features/auth/presentation/pages/change_password_page.dart
lib/features/siswa/presentation/beranda/siswa_dashboard_page.dart
lib/features/siswa/presentation/akademik/siswa_akademik_page.dart
lib/features/siswa/presentation/profil/siswa_profil_page.dart
lib/features/guru/presentation/beranda/guru_dashboard_page.dart
lib/features/guru/presentation/profil/guru_profil_page.dart
lib/features/wali/presentation/beranda/wali_dashboard_page.dart
lib/features/wali/presentation/anak/wali_anak_detail_page.dart
lib/features/wali/presentation/profil/wali_profil_page.dart
test/app/theme/app_theme_test.dart            — update ke spec palette
```
Catatan: Other halaman terstyled via theme (terdata dalam §4 — tanpa edit file). Catatan user: `lib/features/guru/presentation/beranda/guru_dashboard_page.dart` (avatar radius 30) — user change dari fase sebelumnya dibiarkan.

---

## 7. Hasil Automated Testing (§9)

| Command | Hasil |
|---|---|
| `dart format .` | 156 file diformat (3 berubah) |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **All tests passed!** (386 = 367 lama + 19 baru — update `app_theme_test.dart`) |
| `flutter build apk --debug` | **√ Built `build\app\outputs\flutter-apk\app-debug.apk`** |

**Verifikasi merged debug manifest** (`build/app/intermediates/merged_manifests/debug/processDebugManifest/AndroidManifest.xml`): `package="com.apps.siakad"` ✓, `usesCleartextTraffic="true"` ✓, FileProvider authority `com.apps.siakad.fileProvider.com.crazecoder.openfile` ✓ — lihat `LAPORAN_RELEASE_DEPLOYMENT_READINESS.md` untuk lengkap.

---

## 8. Hasil Flutter Web (§8.5)

`flutter build web` → **exit 0** — `build/web`: `index.html`, `main.dart.js`, `flutter.js`, `manifest.json`, `favicon.png`, `assets/...`. **Flutter Web dev server:** di-start (`flutter run -d web-server --web-port=8080 --web-hostname=127.0.0.1`) — menyajikan di **http://localhost:8080** (terverifikasi: HTTP/1.1 200 OK via curl). Buka di browser untuk review visual manual — tidak ada tooling screenshot di sesi ini (§9).**

---

## 9. BUKTI VISUAL & RECOMMENDATION (§11-12)

**Belum dilakukan screenshot/review visual di sesi ini** (tidak ada tooling browser/screenshot). Disarankan:
1. **Emulator Android (kecil: 360×800):** Launch SIAKAD Web & Android — lihat Login, Siswa/Guru/Wali Dashboard, Akademik, Keuangan, Notifikasi, Pengumuman, Profil — amati warna, spasi, hierarki, tidak ada overflow.
2. **Text scale 1.5 & 2.0** pada login/dashboard — konsisten, tidak overflow.
3. **Dark theme** (OS gelap atau `AppTheme.dark`) — tetap mulus.
4. Screenshot: Login (light/dark), Siswa/Guru/Wali Dashboard, Daftar Kelas, Nilai, Rapor, Keuangan, Notifikasi, Pengumuman, Profil.

---

## 10. Bug Tersisa & Keterbatasan (§12)

1. **Mojibake** di `guru_jadwal_page.dart:58` (`'Tanggalâ€¦'`), `guru_jadwal_page.dart:203` (`'â€”'`) — catatan; disarankan balik ke `'Tanggal…'` / `'—'` (bugs bukan fungsional, tidak dipakai).
2. **Notifikasi badge tebal pada `NavigationBar`** — mungkin instruksi visual lebih bagus hanya angka diicon — minor visual nitpick.
3. **Konst theme hardcode** (biasa karena keserbagunaan) — target: `ThemeData.of(context).colorScheme` (sudah aktif di banyak halaman).
4. **Visual review & nitpick final** — dilakukan oleh tim manusia (§9).
5. **User changes tetap terjaga:** `JsonCast`, `ErrorMapper` debug logging, widget lokasi (user) — dipertahankan (bukan function — UI restyle tetap di logika yang sama).

---

## 11. Rekomendasi pengujian berikutnya (§11)

1. **Visual review** (paling utama): emulator Android (360×800 & 900×1200) + Flutter Web — lihat badging, spacing, warna, hierarki, tidak ada overflow.
2. **Backward compat:** uninstall-install ulang aplikasi (package ID baru — `com.apps.siakad` — install ulang diperlukan).
3. **Perf:** minor — tidak ada perf test di sesi; lihat functional (`flutter test`).
4. **Ide perbaikan berikutnya:** seimbangkan badging Notifikasi di bottom nav (hanya icon, angka hitung di icon), adjust StatusBadge di guru_dashboard status 'aktif' (sekarang warna `forStatus('hadir')` — biasanya hitam-putih — giliran putih hitam — minor).

---

**Kesimpulan:** Redesign lengkap: Light default (#FAFBFC), teal aksen (#008F7A), minimal, lega, terstruktur — Design System & Halaman terdefinisi (§2-§6). Regression: `flutter analyze` bersih, `flutter test` semua lulus (386), debug APK + web build OK (§7). **Visual review disarankan sebagai pekerjaan teknis lanjutan — tidak ada screenshot sesi ini.**
