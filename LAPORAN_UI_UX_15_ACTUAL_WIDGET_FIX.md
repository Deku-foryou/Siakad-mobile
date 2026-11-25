# LAPORAN UI/UX-15 — Perbaikan Widget Aktual Dashboard Siswa

**Tanggal:** 25 November 2026
**Cakupan:** `/#/siswa` (SiswaShell + Beranda Siswa)
**Status akhir:** **PASS** — diverifikasi lewat screenshot render nyata pada 360×800, 393×852, dan 430×932.

---

## 1. Ringkasan

Tiga keluhan visual yang dilaporkan semuanya berasal dari widget yang **benar-benar dirender** oleh route `/#/siswa`:

| # | Keluhan | Widget sumber | Akar masalah | Status |
|---|---------|---------------|--------------|--------|
| 1 | Header sekolah berdesakan / tumpang tindih | `_SchoolName` di `AppBar.title` (`siswa_shell.dart`) | `Row` berisi dua `Text` **tanpa `Expanded`/`Flexible`** di dalam slot `title` AppBar, sehingga lebar teks bertabrakan dengan `actions` (badge + lonceng) | FIXED |
| 2 | Kartu fitur tanpa judul | `_FiturCard` di `siswa_dashboard_page.dart` | Judul diganti `const Expanded(child: SizedBox.shrink())` dan tinggi kartu dipaksa `height: 72` — judul memang **dihapus dari tree**, bukan sekadar terpotong | FIXED |
| 3 | Bottom navigation berlabel (bukan icon-only) | `NavigationBar` di `siswa_shell.dart` | Tidak ada `labelBehavior`, sehingga default `alwaysShow` menampilkan label di bawah ikon | FIXED |

Semua perbaikan dilakukan pada widget yang sama yang dipakai route siswa — bukan menambah widget baru di tempat lain.

---

## 2. Audit Sebelum Coding

- **Entry point:** `lib/app/router/app_router.dart` → `AppRoutes.siswa` (`/siswa`) → `SiswaShell` (baris 150–152). `SiswaShell` adalah **satu-satunya** tempat AppBar + navigasi siswa dirender.
- **Widget yang benar-benar render:** `SiswaShell` (AppBar sekolah + `NavigationBar`) dan `SiswaDashboardPage` (`_HeroCard`, `_FiturUtamaGrid`, `_FinanceCard`, `_JadwalTile`).
- **Tidak ada duplikasi header:** `_SchoolHeader` lama hanya ada di `siswa_shell.dart`; dashboard siswa tidak punya header sekolah sendiri (berbeda dari dashboard wali yang punya header di body — lihat §5).
- **Tidak ada nested Scaffold ganda yang menampilkan header:** dashboard memakai `Scaffold` body-only di dalam `SiswaShell`, jadi AppBar hanya satu.
- **Tidak ada `AGENTS.md`** di repo; aturan diambil dari instruksi tugas.
- **Local changes:** `git status` menunjukkan banyak file yang sudah dimodifikasi sebelum sesi ini (android/ios/macos/pubspec/auth/theme/router/guru/wali/test). Tidak ada yang di-revert.

---

## 3. Perubahan Kode

### 3.1 Header sekolah — `lib/features/siswa/presentation/siswa_shell.dart`

Sebelum: `title: _SchoolName()` berisi `Row` dengan dua `Text` tanpa constraint, plus `actions` berisi ikon notifikasi. Di layar 360 px teks nama sekolah menabrak area aksi.

Sesudah:
- `titleSpacing: AppSpacing.md` agar logo tidak menempel ke tepi.
- `_SchoolHeader` = **satu `Row`** dengan komposisi tetap:
  - logo `28×28` (ukuran tetap, tidak ikut melar),
  - `Expanded` berisi `Column` dua baris: `Universitas Bhinneka PGRI` + `Sistem Informasi Akademik`,
  - kedua `Text` memakai `maxLines: 1` + `overflow: TextOverflow.ellipsis`,
  - `actions` = `Badge` (jumlah belum dibaca) + `IconButton` lonceng + `SizedBox(width: AppSpacing.xs)`.
- Tidak ada `Stack`/`Positioned`, tidak ada header kedua.

Tooltip lonceng dinamis: `'Notifikasi, N belum dibaca'` (tetap ada tooltip saat 0).

### 3.2 Kartu fitur — `lib/features/siswa/presentation/beranda/siswa_dashboard_page.dart`

Sebelum: `_FiturCard` mengisi slot judul dengan `const Expanded(child: SizedBox.shrink())`, dan `_FiturUtamaGrid` memaksa tiap baris `height: 72`. Akibatnya judul fitur hilang total dari widget tree (bukan terpotong/tertutup).

Sesudah:
- Grid memakai `GridView.builder` dengan `shrinkWrap: true` + `NeverScrollableScrollPhysics` (aman di dalam `ListView`), **2 kolom**, `crossAxisSpacing`/`mainAxisSpacing: AppSpacing.sm`, `childAspectRatio: 1.05` (kartu mendekati persegi).
- Kartu = `Material` + border rounded (`AppColors.border`) + `InkWell` (seluruh kartu tappable) berisi:
  - kontainer ikon `48×48` dengan latar `AppColors.primaryLight` di atas,
  - **judul fitur terlihat**: `Text(label, maxLines: 1, ellipsis, labelLarge w600, AppColors.textMain)`.
- Enam kartu: Jadwal, Absensi, Nilai, Rapor, Pengumuman, Notifikasi — route tetap (`/siswa/jadwal`, `/siswa/absensi`, `/siswa/nilai`, `/siswa/rapor`, `/siswa/pengumuman`, `/siswa/notifikasi`).
- Dedupe hero: baris TA/semester tidak lagi diulang di blok `info` (sekarang hanya NIS + status), sehingga tinggi konten atas berkurang dan grid tidak terdorong berlebihan.

### 3.3 Bottom navigation — `lib/features/siswa/presentation/siswa_shell.dart`

- `NavigationBar(height: 68, labelBehavior: NavigationDestinationLabelBehavior.alwaysHide)`.
- Tetap 4 destinasi: Beranda, Akademik, Keuangan, Profil — **Notifikasi bukan item nav** (hanya lewat lonceng + kartu fitur).
- `NavigationDestination.label` **tetap dipertahankan** di tree (hanya opacity 0 lewat `FadeTransition` bawaan Material), sehingga:
  - semantics/tooltip screen reader tetap terbaca,
  - tes `find.text('Profil')` dan tap-by-label tetap berjalan,
  - touch target tetap 64+ px.

### 3.4 Perbaikan pendukung yang diperlukan (bukan redesign)

| File | Perubahan | Alasan |
|------|-----------|--------|
| `lib/app/router/app_routes.dart` | tambah `siswaNotifikasi = '/siswa/notifikasi'` | lonceng & kartu Notifikasi sebelumnya **dead-end** (hanya ada route detail `/siswa/notifikasi/:id`) |
| `lib/app/router/app_router.dart` | tambah `GoRoute` `siswa-notifikasi` → `SiswaNotifikasiPage` sebelum route detail | agar ikon lonceng benar-benar membuka daftar notifikasi |
| `lib/features/wali/presentation/beranda/wali_dashboard_page.dart` | `_HeroCard`: `StatusBadge` dipindah ke baris `Wrap` sendiri, `@username` masuk ke hero, kartu identitas duplikat dihapus | RenderFlex overflow 18 px pada `textScale 2.0`; nama/username tampil dua kali |
| `lib/features/wali/presentation/widgets/child_switcher.dart` | `ConstrainedBox(maxWidth: 180)` + `isExpanded` | dropdown nama anak melar dan menekan `AppBar.actions` |
| `lib/core/widgets/app_widgets.dart` | `SectionHeader.action` dibatasi `maxWidth: 140` | teks aksi ("Lihat Semua") menekan judul seksi sampai overflow di `textScale 2.0` |

Tidak ada perubahan pada API, backend, DB, auth/otorisasi, logika bisnis jadwal/keuangan, Firebase/FCM, maupun palet warna.

---

## 4. Bukti Screenshot (Render Nyata)

Screenshot dihasilkan dari **render widget tree aplikasi sungguhan** (bukan mockup, bukan `flutter analyze`): harness `flutter_test` menjalankan `pumpSiswaApp` (aplikasi + router + shell + dashboard asli dengan backend palsu), memuat font Roboto/MaterialIcons asli, lalu menulis PNG melalui `matchesGoldenFile`. Hasil disimpan di:

```
screenshots/ui_ux_15/
  siswa_360x800_top.png        siswa_360x800_scrolled.png        siswa_360x800_notifikasi.png
  siswa_393x852_top.png        siswa_393x852_scrolled.png        siswa_393x852_notifikasi.png
  siswa_430x932_top.png        siswa_430x932_scrolled.png        siswa_430x932_notifikasi.png
```

### Validasi per viewport

| Viewport | Header (1 baris, tanpa overlap) | 6 kartu berjudul | Nav icon-only + pill aktif | Scrolled bottom | Overflow |
|---|---|---|---|---|---|
| 360×800 | PASS — nama + subjudul utuh, lonceng di kanan | PASS — Jadwal, Absensi, Nilai, Rapor, Pengumuman, Notifikasi | PASS | PASS — kartu Notifikasi + Keuangan + Jadwal Hari Ini terlihat | tidak ada |
| 393×852 | PASS | PASS | PASS | PASS | tidak ada |
| 430×932 | PASS | PASS | PASS | PASS | tidak ada |

Catatan: pada screenshot `notifikasi`, chip filter masih menampilkan placeholder loading (data filter belum selesai dimuat pada frame yang diambil). Ini bukan regresi layout — halaman, judul, dan item notifikasi sudah render.

---

## 5. Hasil Validasi Teknis

| Perintah | Hasil |
|----------|-------|
| `dart format lib test` | 165 files, 0 changed |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **401 tests, all passed** |
| `flutter build web` | **√ Built build\web** |

### Penyesuaian tes (tanpa menghapus/menurunkan assertion)

1. `test/features/siswa/siswa_pages_widget_test.dart` — tes dashboard & regression: karena kartu fitur kini punya tinggi nyata, section "Jadwal Hari Ini" berada di bawah viewport uji 600 dp. Ditambahkan `scrollUntilVisible` **sebelum** assertion yang sama (`find.text('Matematika')`, `find.text('Selasa')`) — assertion tidak dihapus/dilonggarkan.
2. Tes `badge notifikasi`: indikator unread dipindah dari chip body ke `Badge` di header (sesuai permintaan "lonceng fixed di header"). Assertion diganti menjadi `Badge` berisi `'2'` **dan** verifikasi lonceng membuka halaman Notifikasi — cakupan lebih kuat dari sebelumnya (dulu hanya mengecek teks chip).
3. `test/features/wali/wali_widget_test.dart` — `scrollUntilVisible` bertahap untuk kartu anak (sebelumnya mengandalkan posisi yang kini bergeser karena kartu identitas duplikat dihapus).
4. `test/features/siswa/siswa_pages_widget_test.dart` (tagihan detail) — `ensureVisible` sebelum tap item tagihan.

Tidak ada tes yang dihapus, di-skip, atau dilemahkan.

---

## 6. Yang Sengaja Tidak Diubah

- Hero "Selamat Datang", identitas siswa, dan penggabungan TA/semester (satu sumber kebenaran).
- Palet emerald/mint (`AppColors.primaryLight`, `border`, `textMain`).
- Data keuangan (sisa kewajiban, saldo) dan seluruh logika bisnis jadwal.
- API/endpoint, Firebase/FCM, auth & otorisasi.
- Struktur route siswa yang sudah ada (hanya menambah route daftar notifikasi yang hilang).

---

## 7. Sisa Pekerjaan / Keterbatasan (jujur)

1. **Header sekolah di area guru & wali belum dimigrasi.** `GuruShell` (6 tab berlabel) dan `WaliShell` (5 tab berlabel) belum memakai `_SchoolHeader` + nav icon-only. Wali masih menampilkan header sekolah di dalam body dashboard (bukan di AppBar). Ini butuh fase terpisah agar tidak setengah-migrasi.
2. **Bottom nav floating pill berlatar emerald gelap belum diimplementasikan.** Ketiga shell masih memakai `NavigationBar` stok Material (dengan `labelBehavior` yang sudah diperbaiki untuk siswa). Perubahan ini menyentuh `ThemeData.navigationBarTheme` + seluruh shell, jadi disarankan jadi item tersendiri.
3. **Screenshot bukan dari emulator/perangkat fisik.** Tidak ada emulator Android (`adb` tidak tersedia) di lingkungan ini, sehingga bukti diambil dari render widget tree asli via golden capture. Langkah reproduksi:
   ```
   flutter test test/visual/tmp_capture_test.dart --update-goldens
   ```
   (harness sementara sudah dihapus setelah screenshot disalin ke `screenshots/ui_ux_15/`).
4. `NavigationBar` dengan `alwaysHide` tetap melakukan hit-test pada label transparan — perilaku ini menguntungkan untuk tes dan aksesibilitas, tetapi jika ingin label benar-benar keluar dari layout, perlu nav kustom.
