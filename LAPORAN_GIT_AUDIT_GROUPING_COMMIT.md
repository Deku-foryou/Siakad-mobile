# LAPORAN GIT AUDIT, GROUPING & COMMIT — SIAKAD

**Tanggal:** 2026-11-25
**Lingkup:** audit, pengelompokan, dan commit lokal untuk 2 repository. **Tidak ada push.**

---

## 1. Backend (BE)

- **Root:** `C:\project-reyhan\template web`
- **Repository:** `Sistem-Siakad-Sekolah`
- **Remote:** `https://github.com/Deku-foryou/Sistem-Siakad-Sekolah.git` (tidak diubah)
- **Branch:** `main`

### Kondisi sebelum commit
- Branch `main`, sinkron dengan `origin/main` (belum ada commit lokal tambahan).
- **Tidak ada perubahan staged** saat audit dimulai. Index bersih.
- 5 file tracked termodifikasi + 15 file untracked.
- Seluruh perubahan berupa satu rangkaian kerja FCM (token perangkat, pengirim notifikasi, reliability, migration, test, dokumentasi).
- Tidak ada `.env`, service account, private key, keystore, atau dump database di daftar untracked. `.env`, `*.sql`, `*.key` sudah diabaikan oleh `.gitignore`.

### Kelompok tahap yang diidentifikasi
1. **Integrasi Firebase Cloud Messaging backend** — endpoint token perangkat, service & model token, pengirim FCM HTTP v1 via service account JWT, job pengiriman pasca-commit, status pengiriman per token, hardening claim/error, migration 000001–000004, pengujian feature/unit, serta dokumentasi REST API dan laporan integrasi.

   Kelompok ini **sengaja tidak dipecah**: `SendFcmNotificationJob` memakai tabel dari migration 000003/000004, `FcmSenderService` memuat klasifikasi error, `NotifikasiService`/`Notifikasi` memuat dispatch & cast, dan dokumen laporan menjelaskan keseluruhan unit yang sama. Memisahkannya akan menghasilkan commit antara dengan job yang merujuk tabel/service yang belum ada. Sesuai aturan penempatan file lintas tahap, file ditempatkan pada kelompok paling tepat dan alasannya dicatat di sini.

### Commit yang dibuat
| Hash | Pesan | File utama |
|---|---|---|
| `968bf07` | `feat(fcm): add device token API and reliable push delivery` | `app/Http/Controllers/Api/V1/FcmTokenController.php`, `app/Services/FcmDeviceTokenService.php`, `app/Services/FcmSenderService.php`, `app/Jobs/SendFcmNotificationJob.php`, `app/Models/FcmDeviceToken.php`, `app/Models/NotifikasiFcmDelivery.php`, `config/fcm.php`, 4 migration FCM, 3 file test, `DOKUMENTASI_REST_API_SIAKAD.md`, `LAPORAN_FIREBASE_INTEGRASI.md`, plus modifikasi `AuthController.php`, `Notifikasi.php`, `NotifikasiService.php`, `routes/api.php` |

- Total: **20 file**, 2173 insertions, 2 deletions.

### File yang sengaja tidak di-commit
- Tidak ada. Semua perubahan BE relevan dan aman masuk ke satu kelompok FCM.
- `storage/app/fcm_service_account.json` memang **tidak ada** di working tree (kredensial dipasang manual oleh operasional, sesuai laporan integrasi).

### Kondisi Git setelah selesai
- `git status`: **bersih**.
- `git log`: `968bf07` di atas `41ea27a`; branch `main` **ahead 1**.
- Tidak ada `push`, `fetch`, `pull`, `reset`, `restore`, `checkout`, `switch`, `stash`, `rebase`, `merge`, perubahan remote, atau perubahan konfigurasi Git.

---

## 2. Frontend (FE)

- **Root:** `C:\project-reyhan\siakad-mobile`
- **Repository:** `SIAKAD Mobile`
- **Remote:** `https://github.com/Deku-foryou/Siakad-mobile.git` (tidak diubah)
- **Branch:** `main`

### Kondisi sebelum commit
- Branch `main`, sudah **ahead 6** dari `origin/main` (6 commit lokal lama, tidak disentuh).
- **Tidak ada perubahan staged** saat audit dimulai.
- 45 perubahan tracked (modifikasi + 5 penghapusan dokumen yang disengaja oleh pengguna) dan 15 file untracked aplikasi, plus direktori tooling lokal `.opencode/`.
- Audit isi diff dilakukan per direktori: native Android/iOS/macOS/Windows, dependency, router/theme/core, auth/session, fitur guru/siswa/wali, test, dan dokumen laporan.
- Bukti kronologi: timestamp file menunjukkan klaster 23–24 Nov (Firebase native + FCM), 25 Nov pagi (normalisasi teks + tab notifikasi guru), 25 Nov siang (redesign emerald + UI/UX 14–15).

### Kelompok tahap yang diidentifikasi
1. **Firebase foundation + FCM lifecycle** — plugin native, notifikasi channel, dependencies, inisialisasi Firebase/Crashlytics/Performance/Analytics, handler FCM foreground/background/terminated, token registration pada login & unregister saat logout/sesi berakhir, navigasi tap notifikasi, provider & konstanta versi, test hardening.
2. **Normalisasi encoding + tab notifikasi guru** — perbaikan mojibake teks UI dan komentar model, separator literal, penambahan tab Notifikasi pada shell guru.
3. **Redesign UI/UX Fase 14–15** — palet emerald/mint, hero card & branding sekolah pada dashboard siswa/guru/wali, AppBar + bottom nav siswa, route daftar notifikasi, perbaikan overflow widget, penyesuaian test widget, dan kedua laporan UI/UX.
4. **Pembersihan dokumen usang** — penghapusan 5 laporan/checklist lama (penghapusan memang disengaja pengguna).
5. **Launcher pengembangan lokal** — `start.bat`.
6. **Laporan audit Git ini** — dokumen pelengkap hasil audit.

Catatan pembagian file lintas kelompok:
- `pubspec.yaml`: hunk dependency Firebase masuk kelompok 1; hunk `assets: public/ubhi.webp` masuk kelompok 3 (staging per bagian).
- `lib/app/router/app_router.dart`: hunk FCM/analytics masuk kelompok 1; hunk import + `GoRoute` daftar notifikasi siswa masuk kelompok 3 (staging per bagian). Normalisasi BOM berada dalam hunk yang sama dengan import FCM sehingga ikut ke kelompok 1.
- Fase 14 dan 15 digabung dalam satu commit karena perbaikan Fase 15 (`_FiturCard`, header AppBar, `labelBehavior`, overflow wali) **teranyam di hunk yang sama** dengan redesign Fase 14 pada file yang identik. Memisahkannya memerlukan penulisan ulang kode, yang dilarang oleh aturan task. Kedua laporan fase tetap disertakan.

### Commit yang dibuat
| Hash | Pesan | Ringkasan file |
|---|---|---|
| `7f7d5ed` | `feat(firebase): initialize Firebase services and FCM token lifecycle` | 24 file: plugin native Android/iOS/macOS/Windows, `pubspec.yaml` (dependencies), `pubspec.lock`, `lib/main.dart`, `lib/core/{analytics,crashlytics,fcm,notifications,performance}/`, `auth_controller.dart`, `core_providers.dart`, `app_constants.dart`, hunk FCM `app_router.dart`, `firebase.json`, `test/core/fcm/fcm_hardening_test.dart` |
| `bb4dcb5` | `fix(ui): normalize text encoding and add guru notification tab` | 10 file: `formatters.dart`, model & halaman guru, `guru_shell.dart`, `guru_tab_index.dart`, halaman notifikasi/pengumuman/absensi siswa |
| `a3012ea` | `feat(ui): refresh dashboards with emerald branding and UX fixes` | 20 file: `app_colors.dart`, `app_theme.dart`, dashboard siswa/guru/wali, `siswa_shell.dart`, `child_switcher.dart`, `app_widgets.dart`, `app_routes.dart`, hunk route `app_router.dart`, `pubspec.yaml` (asset), `public/ubhi.webp`, 5 file test, `LAPORAN_UI_UX_14_VISUAL_REGRESSION_FIX.md`, `LAPORAN_UI_UX_15_ACTUAL_WIDGET_FIX.md` |
| `b8b2154` | `docs: remove outdated UAT, release and audit reports` | 5 file dokumen lama dihapus: `CHECKLIST_FINAL_UAT_RELEASE.md`, `CHECKLIST_UAT_ANDROID_PHASE_6.md`, `LAPORAN_FULL_FUNCTIONAL_AUDIT_SIAKAD_MOBILE.md`, `LAPORAN_RELEASE_DEPLOYMENT_READINESS.md`, `LAPORAN_UI_UX_REDESIGN_FLUTTER.md` |
| `8eb5868` | `chore(dev): add local web development launcher` | `start.bat` |
| *(laporan ini)* | `docs: add git audit grouping report` | `LAPORAN_GIT_AUDIT_GROUPING_COMMIT.md` (hash tidak dicantumkan agar tidak self-referensial) |

### File yang sengaja tidak di-commit
- `.opencode/` — data tooling lokal OpenCode (skill/reference), bukan bagian dari aplikasi.
- `android/app/google-services.json` dan `lib/firebase_options.dart` — konfigurasi klien Firebase yang memuat API key klien. Statusnya ambigu terhadap aturan "jangan commit API key" dan repo belum punya riwayat/kebijakan untuk file ini, maka **tidak di-stage** dan dicatat sebagai pending. Keduanya masih utuh di working tree; tidak diubah atau dihapus.
- Tidak ada `.env`, keystore, `key.properties`, service account, GoogleService-Info.plist, atau build output yang masuk commit. Aturan `.gitignore` untuk signing credentials tetap dipertahankan.

### Kondisi Git setelah selesai
- `git status`: hanya 3 entri untracked yang disengaja (` .opencode/`, dua file konfigurasi klien Firebase di atas).
- Branch `main` **ahead 12** (6 commit lama + 6 commit baru termasuk laporan ini).
- Tidak ada perubahan pengguna yang hilang; tidak ada file sensitif yang ter-commit; tidak ada commit kosong.

---

## 3. Ringkasan

| Item | Backend | Frontend | Total |
|---|---|---|---|
| Commit baru | 1 | 6 (termasuk laporan) | **7** |
| File masuk commit | 20 | 61 (60 + laporan) | **81** |

### Perubahan masih pending (FE)
- `.opencode/`
- `android/app/google-services.json`
- `lib/firebase_options.dart`

### File sensitif/ambigū yang dikecualikan (tanpa nilai)
- `android/app/google-services.json` — konfigurasi klien Android Firebase (mengandung API key klien).
- `lib/firebase_options.dart` — opsi klien Firebase yang dihasilkan FlutterFire CLI (mengandung API key klien).
- `.opencode/` — bukan sensitif, tetapi tooling lokal di luar scope aplikasi.

### Konfirmasi
- **Tidak ada push ke GitHub.** Seluruh commit hanya berada di riwayat lokal masing-masing repository.
- Tidak ada `pull`, `fetch`, `reset`, `restore`, `checkout`, `switch`, `stash`, `rebase`, `merge`, penghapusan branch, perubahan remote, atau perubahan konfigurasi Git global.
- Tidak ada kode aplikasi yang diubah hanya untuk keperluan pengelompokan commit.
- Tidak ada test suite yang dijalankan berulang kali hanya untuk keperluan Git; hasil validasi yang tersedia di laporan fase dipakai sebagai referensi.
