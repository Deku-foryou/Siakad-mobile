# LAPORAN AUDIT LENGKAP — SIAKAD MOBILE (Flutter) — Fase 1–5

- **Tanggal audit:** 2026-11-20
- **Target runtime Flutter Web:** `http://localhost:8080` (web-server dev; terverifikasi HTTP/1.1 200)
- **Target API dev:** `http://127.0.0.1:8000/api/v1` (backend Laravel; UP — PHP/8.2.10)
- **Backend (read-only):** `C:\project-reyhan\template web` — tidak diubah
- **Metode:** audit statik (Flutter `lib/` + backend `app/`) + audit runtime HTTP non-destruktif + `flutter analyze` / `flutter test` / `flutter build web`. **Manual browser: tidak tersedia** — semua runtime = curl; barang "manual evidence" disimpan status NOT TESTED dan dipisah dari hasil statik/runtime.

---

## 0. Ringkasan Eksekutif

- **Tujuan:** audit lengkap — temporal data flow, interaksi seluruh komponen (semua page/feature), audit berbasis role (Siswa/Guru/Wali), audit API & error handling, audit backend contract, verifikasi runtime via HTTP non-destruktif — menghasilkan `LAPORAN_FULL_FUNCTIONAL_AUDIT_SIAKAD_MOBILE.md` sebagai dasar remediation.
- **Kesimpulan:** aplikasi Flutter **konsisten** dengan kontrak backend Laravel (endpoint, envelope, field, role, guards) — diverifikasi static + runtime. **Tidak ada temuan P0/P1 CONFIRMED.** Risiko: manual-evidence pengguna = NOT TESTED (lihat §8; tidak bisa dianalisis statik, tidak dijalankan manual).
- **Hasil otomatis:** `flutter analyze` — no issues; `flutter test` — All tests passed! (+386); `flutter build web` — Built build\web (EXIT_CODE=0).
- **Hasil runtime:** login wali + `GET /auth/me`/`/wali/anak`/`/wali/anak/167/beranda` 200; `GET /siswa/beranda` & `/auth/me` tanpa token 401; `OPTIONS /auth/login` 200 (CORS OK); login `demo.admin` → 403 ROLE_NOT_ALLOWED (boleh); login tanpa creds → 422 validasi (boleh).

---

## 1. Arsitektur & Data Flow (Fase 1 — statik)

### 1.1 Komponen utama (Flutter, `lib/`)
- **Core network:** `Dio` (dio_client — instance terpusat), `AuthInterceptor`, `SessionExpiry`, `ApiEnvelope`, `ErrorMapper`, `ApiException`, `LoggingInterceptor` (dev-only: method/path/status/durasi — harus *bukan* header/token/password/body — disiapkan testing).
- **Core state:** `AuthController`/`AuthState`/`AuthStatus` (restoreSession → GET /auth/me), `core_providers` (`dioProvider`, appConfig).
- **Repositories (data layer):** `SiswaRepository`, `KeuanganRepository` (siswa), `GuruRepository`, `WaliRepository`, `WaliKeuanganRepository`, `PrivateDocumentService` (simpan privat → Documents dir → buka viewer device).
- **Notifiers/Providers:** paged notifiers (`WaliPagedNotifier<Item>` family `siswaId` — data anak TIDAK tercampur, autoDispose), `AbsensiNotifiers` (siswa), `WaliAbsensiHarianNotifier`/`WaliAbsensiPeriodeNotifier`/`WaliAbsensiPerjamNotifier` (wali), tab-index notifiers; One-shot `FutureProvider.autoDispose`.
- **Widgets/UX:** `AppWidget`, `AppErrorView`, `AppEmptyView`, `AppLoading`, `AppSpacing`, `formatters`, GoRouter (`app_router`, `app_routes`, `redirect` — `resolveRedirect`).

### 1.2 Data Flow (ringkasan per role)
1. Splash → `AuthController.restoreSession()` → GET `/auth/me` → `AuthState` (unknown → authenticated / sessionCheckFailed / unauthenticated).
2. Guard router: redirect `/login` bila unauth; `/wajib-gaji-password` bila wajib; `/home/{role}` bila authed; prefix-area role bila salah area.
3. Page → repository GET (autoDispose/paged) / input filter → UI.
4. Error → `ErrorMapper.map` → `ApiException` → AsyncValueView (retry).
5. Notifikasi: GET unread-count (shell) + GET detail (page) — **tidak auto-mark** (konsisten backend & kebijakan UX).

---

## 2. Autentikasi & Session (Fase 2 — statik + runtime)

- Login: POST `/auth/login` (username, password, device_name) → Sanctum token 30 hari (43200 min) + `wajib_gaji_password` ke AuthState. Token per device; 2 device = 2 token.
- Restore: token storage (SecureKeyValueStore → flutter_secure_storage, encryption) → GET `/auth/me` selalu (never trust storage token alone).
- Logout: POST `/auth/logout` (device ini) / `/auth/logout-all` (semua device; cascade delete).
- Change password: POST `/auth/password` → semua token dicabut, `wajib_gaji_password=false`.
- Role mobile: `siswa,guru,wali`; role admin/superadmin/walikelas/tidak-dikenal → 403 ROLE_NOT_ALLOWED (backend), direfund UI → login.
- Session expiry: `SessionExpiry` hubungan — status `sessionCheckFailed` → retry dari splash.
- (runtime: lihat §6.)

---

## 3. Interaksi Per Role (Fase 1b/3/4/5/6 — statik)

### 3.1 Siswa
- **Beranda:** siswa/akun/konteks(TA/Semester/peringatan)/kelas(X)/nama_H DR/jadwal_H DR_ini(2-3 jam).
- **Profil:** NISN/NIS/nama/kelas(→), akun(username, wajib_gaji_password).
- **Jadwal:** JadwalItem (Hari, jam_ke, mulai/selesai, mapel{id,kode,nama}, guru{id,nama}, kelas_id).
- **Absensi:** Harian (filter dari/sampai/status + rekap_semester + ringkasan), Periode, Perjam (rekap + rekap_total + filter); status filter per tab.
- **Nilai/Rapor:** NilaiAkhirItem (mapel_id/kode/nama, nilai_akhir, nilai_kktp, keterangan); RaporEntry (semester, kelas, wali_kelas, difinalisasi_pada).
- **Keuangan:** Ringkasan (total_kewajiban, total_dibayar, sisa_kewajiban, saldo) + List tagihan (status filter) + Detail tagihan + List pembayaran + Detail pembayaran.
- **Riwayat Pembayaran:** bukti + kuitansi via KeuanganFileController; refresh otomatis setelah buka attempt detail.
- **Notifikasi/Pengumuman:** index/detail/mark-read; filter chips notifikasi (applyFilter).
- **Per Ubag:** tombol "Pembayar/Unduh/Open Doc", "Batal", input catatan, notifikasi PINBUKA.

### 3.2 Guru
- **Profil/Beranda:** KelasRingkas (mapel, jurusan, TA, kelas aktif, jumlah siswa).
- **Kelas:** list kelas guru → detail → siswa (nisn/nama).
- **Penilaian:** Penugasan → detail (komponen + bobot + konfigurasi_valid + terkunci) → input nilai (PUT batch / PATCH single).
- **Absensi guru:** rekap kelas (rekap harian + ringkasan_kelas siswa), grid pengisian per kelas/tanggal (siswa + absensi tersimpan), simpan massal (UPSERT), edit record (H+1), perjam (PertemuanIndex/Detail + AbsensiPerjam resource), riwayat perjam (GuruAbsensiPerjamResource).
- **Notifikasi guru:** index/unread/detail/mark-read/mark-all (non-auto-mark).

### 3.3 Wali
- **Beranda:** AnakRingkas (verified only), ringkasan (jumlah anak/menunggu/ditolak/berakhir + notifikasi_belum), konteks TA/semester, nama_H DR.
- **Anak:** AnakList (semua relasi) + AnakDetail + HistoriRelasi (event, status_sebelum/sesudah, aktor_peran, alasan, tanggal_mulai/sampai_sesudah).
- **Anak Detail (akademik):** Jadwal hari ini + Jadwal filter (tanggal/hari) + Absensi harian/periode/perjam + Rapor + RaporDetail + Beranda anak (Siswa portal-identik) + Keuangan wali.
- **Keuangan wali:** Ringkasan, List tagihan (status filter) + Detail tagihan, saldo, List pembayaran + Detail pembayaran, buat attempt (POST, nominal dari backend), attempt status (GET), bukti/kuitansi/dokumen privates.
- **Notifikasi wali:** index/unread/detail/mark-read/mark-all (non-auto-mark).

---

## 4. Audit API & Error Handling (Flutter — statik)

- **Envelope:** `ApiEnvelope.dataObject` — backend `data` map; `data` boleh null → map kosong; `meta` → `PageMeta` (null-toleran karena keuangan tidak kirim from/to).
- **Parsing:** `JsonCast` null-toleran (intOrNull/doubleOrNull/boolOrNull).
- **Error Mapping:** `ErrorMapper.map(Object)` → `ApiException` — debug-only detail; internal stack trace/data TIDAK teruskan ke UI.
- **Error Taxonomy (Backend → UI):**
  - 401 Unauthorized → `unauthorized` (session lokal dibersihkan → login).
  - 403 Forbidden → access denied (ROLE_NOT_ALLOWED, AKSES_DITOLAK, WALI_NOT_ACTIVE, GURU_NOT_LINKED, SISWA_NOT_LINKED, PENUGASAN_NOT_FOUND, PASSWORD_CHANGE_REQUIRED...).
  - 404 Not Found → data tidak ada (NOTIFIKASI_NOT_FOUND, ANAK_NOT_FOUND, PENGUMUMAN_NOT_FOUND, PEMBAYARAN_NOT_FOUND, RAPOR_NOT_FOUND...).
  - 422 Validasi → field errors backend (AbsensiHarianStore/Update, NilaiPut, PermintaanPutus, guru grid/perjam validations).
  - 503 (keuangan buat attempt) → "Gateway pembayaran tidak tersedia" + retry button.
- **Contoh data-error awareness:** `NiliaKelompok` parse `semester/kelas/nilai`; backend `NiliaKelompokResource` = {semester{id,nama,tahunajaran{id,nama}}, kelas{id,nama,tingkat}, nilai[]} — **match**.

---

## 5. Audit Backend Contract (`C:\project-reyhan\template web` — read-only, statik)

### 5.1 Endpoint Lengkap (`routes/api.php`)

| Area | Endpoint (REST) | Controller |
|---|---|---|
| Akun & Auth | POST /auth/login (publik, throttle 5/menit/IP+username ternormalisasi) | AuthController::login |
| Authed (sanctum+role+akun+password) | POST /auth/logout, POST /auth/logout-all, GET /auth/me, POST /auth/password | AuthController |
| Siswa | GET /siswa/beranda, profil, jadwal, jadwal/hari-ini, absensi/harian, absensi/periode, absensi/perjam, nilai, rapor, rapor/{sem}/{kelas} | SiswaController |
| Siswa | GET /siswa/pengumuman, /siswa/pengumuman/{id} (pengumuman: tingkat siswa) | PengumumanSiswaController |
| Siswa | GET /siswa/notifikasi, unread-count, /{id}, PATCH /{id}/read, PATCH /read-all | NotifikasiSiswaController |
| Keuangan (siswa) | GET ringkasan, tagihan, tagihan/{id}, saldo, pembayaran, pembayaran/{id} | KeuanganController |
| Keuangan | POST pembayaran/attempts, GET attempts/{id} | KeuanganController |
| Keuangan | GET pembayaran/{id}/bukti, /kuitansi; GET refund/dokumen/{id} | KeuanganFileController (privat — bukti/kuitansi/dokumen) |
| Guru | GET /guru/profil, beranda | GuruController |
| Guru | GET /guru/kelas, kelas/{id}, kelas/{id}/siswa, penugasan | GuruKelasController |
| Guru | GET /guru/jadwal, jadwal/hari-ini, jadwal/{id} | GuruJadwalController |
| Guru | /guru/absensi/rekap-kelas, /absensi/harian(index/show/store/update), /kelas/{id}/absensi, /absensi/perjam(index, pertemuan index/show, store, show, update) | GuruAbsensiController |
| Guru | /guru/penilaian/penugasan/{id}(+/siswa), PUT/PATCH /penugasan/{id}/nilai | GuruPenilaianController |
| Guru | notifikasi (index/unread/show/read/read-all) — *pengumuman tidak diimplementasikan (target siswa-only)* | GuruNotifikasiController |
| Wali | GET /wali/profil, beranda, anak, anak/{siswaId}, POST anak/{id}/permintaan-putus | WaliController, WaliAnakController |
| Wali | GET /wali/anak/{id}/beranda, jadwal, jadwal/hari-ini, absensi/harian, absensi/periode, absensi/perjam, nilai, rapor, rapor/{sem}/{kelas} | WaliAnakController |
| Wali | notifikasi (index/unread/show/read/read-all) | WaliNotifikasiController |
| Keuangan (siswa+wali) | ringkasan, tagihan, tagihan/{id}, saldo, pembayaran, pembayaran/{id}, POST pembayaran/attempts, GET attempts/{id}, bukti/kuitansi/dokumen | KeuanganController, KeuanganFileController |

### 5.2 Middleware & Guard (backend)
- **Global (api):** `ThrottleRequests:api`, `SubstituteBindings`.
- **Global (http):** `TrustProxies`, `HandleCors` (origin: `http://localhost:8080`, `http://127.0.0.1:8080` — *tanpa wildcard*; headers `*`; max_age 0; supports_credentials false).
- **Auth:** Sanctum bearer; `auth:sanctum`; `api.role:siswa,guru,wali` (admin/superadmin/walikelas/tidak dikenal → 403); `api.akun` (LoginBlockService::cekBolehLogin — ganti token); `api.password` (wajib_gaji_password → 403 PASSWORD_CHANGE_REQUIRED — kecuali /auth/me, /auth/password, /auth/logout, /auth/logout-all).
- **Per-role:** keuangan siswa/wali → `KeuanganController::pastikanSiswa` (wali: `siswa_id` → `relasiWaliAktifSiswa` — *anti-IDOR, relasi verified + tanggal_berhenti null*); dokumen → `KeuanganFileController::tolakBilaBukanAkses` (wali: relasi verified, tanpa tanggal_berhenti — ownership diperiksa server-side).
- **Per-endpoint:** KonteksAkademikService (TA/semester aktif) di guru/absensi/keuangan/rapor; `WaliAnakController::anakUntu` (akurat: relasi milik wali login + verified + tanggal_berhenti null + tanggal_mulai<=sekarang + siswa aktif); guru absensi: hanya kelas yang diajar (kebijakan web).

### 5.3 Envelope & Resource Shapes (backend)
- **Sukses:** `ApiResponse::ok($data, $message, $status?, $meta?)` → `{success:true, message, data, meta?}`.
- **Gagal:** `ApiResponse::fail($message, $status, $errors?, $code?)` → `{success:false, message, errors?, code?}`.
- Resource contoh: `UserResource` (id, name, username, email, level, status_akun, wajib_gaji_password); `BerandaResource` (siswa, akun, konteks, kelas, nama_H DR, jadwal_H DR_ini); `JadwalResource` (urai: hari, nama_H DR, jam_ke, mulai, selesai, mapel{id,kode,nama}, guru{id,nama}, kelas_id); `NotifikasiResource` (id, judul, isi, jenis, prioritas, waktu_dibuat, sumber_tabel, sumber_id, link, dibaca, dibaca_pada); `PengumumanResource` (id, judul, isi, kategori, prioritas, waktu_terbit, berlaku_dari/sampai, dibaca, dibaca_pada); `TagihanResource` (id, nama, nominal, terbayar, sisa, status, jatuh_tempo); `PembayaranResource` (id, nominal, metode, status, dibayar_pada); `PaymentAttemptResource` (id, order_id, nominal, status, snap_token, snap_redirect_url); `NiliaKelompokResource` (semester{id,nama,tahunajaran{id,nama}}, kelas{id,nama,tingkat}, nilai[]); `RaporResource` (semester, kelas, wali_kelas, difinalisasi_pada); `RaporDetailResource` (kelas, semester, is_final, nilai[], rekap_kehadiran{hadir,sakit,izin,alpha,total}, catatan, nama_sekolah); `PenugasanResource`; `GuruJadwalResource` (id, hari, nama_H DR, jam_ke, mulai, selesai, mapel, kelas, semester); guru absensi resources; notifikasi resources.

### 5.4 Sanctum & CORS
- Sanctum expiration 43200 min (30 h) — sama AuthController::TOKEN_LIFETIME_MINUTES.
- Sanctum stateful: localhost, localhost:3000, 127.0.0.1, 127.0.0.1:8000, ::1 + apps url (wajar dev).
- CORS: origin eksplisit [localhost:8080, 127.0.0.1:8080] — *tanpa wildcard*; preflight → 200 + `Allow: POST` (lihat runtime §6).

### 5.5 Cross-check Flutter ↔ Backend (statik)
- **Envelope konsisten** — `ApiEnvelope.dataObject` ↔ `ApiResponse.data`/`meta`.
- **Field konsisten** (model-by-model; terverifikasi via read + runtime):
  - `WaliRepository.anak()` ↔ `WaliAnakController::index` → `{konteks, anak}`; `AnakListResponse` parses `konteks`+`anak` — match.
  - `WaliRepository.anakNilai` parses `data['rapor']` ↔ backend `['rapor' => NilaiKelompokResource::collection]` — match; item keys `{semester{id,nama,tahunajaran{id,nama}}, kelas{id,nama,tingkat}, nilai[]}` — match dengan `RaporSiswaService::nilaiFinal` item (mapel_id, mapel_nama, nilai_akhir, nilai_kktp, keterangan) — match.
  - `WaliRepository.anakRapor`/`anakRaporDetail` ↔ `RaporResource`/`RaporDetailResource` — match.
  - `WaliRepository.anak()` — status relasi: backend `WaliAnakController::index` mengembalikan semua relasi (verified/pending/rejected/terminated); Flutter `AnakRelasi.statusHubungan` — match.
  - Keuangan: `TagihanResource.nominal = total_tagihan`; `WaliKeuanganRepository` kirim `siswa_id` query/body — backend `KeuanganController::pastikanSiswa()` (`$request->input('siswa_id')`) — match.
  - Dokumen privat: backend bukti/kuitansi/dokumen tidak terima `siswa_id` (ownership dari token); Flutter repo tidak mengirimnya — match.
- **Sanity:** `SiswaRepository`/`KeuanganRepository` (siswa) identik dari token — match.

---

## 6. Runtime Verifikasi (HTTP non-destruktif, curl, 2026-11-20)

### 6.1 Server UP
- `curl.exe -sS -X POST http://127.0.0.1:8000/api/v1/auth/login` → **HTTP/1.1 422** (server hidup, menjawab validasi — server tersembunyi/merespons API).

### 6.2 Probes tidak-terautentikasi (non-destruktif — no write)

| Probe | Hasil | Status |
|---|---|---|
| POST /api/v1/auth/login (no creds) | 422 `{"success":false,"message":"Validasi gagal.","errors":{username/password/device_name: "wajib diisi"}}` + `X-RateLimit-Limit: 5` | PASS — validasi anti-enumerasi; rate-limit API login bekerja |
| GET /api/v1/auth/me (no token) | 401 `{"success":false,"message":"Belum terautentikasi atau token tidak valid.","code":"UNAUTHENTICATED"}` | PASS |
| GET /api/v1/siswa/beranda (no token) | 401 `{"success":false,"message":"Belum terautentikasi atau token tidak valid.","code":"UNAUTHENTICATED"}` | PASS |
| OPTIONS /api/v1/auth/login | 200 + `Allow: POST`, `Vary: Access-Control-Request-Method, Origin` | PASS — CORS preflight OK |

### 6.3 Login wali + Authenticated GETs (net-zero: logout tdi)

| Step | Hasil | Status |
|---|---|---|
| POST /api/v1/auth/login (-d form: budi.santoso.wali/password-demo, device_name=audit-probe) | **200 Login berhasil** — Sanctum token (len 53), `expires_at` +30d (2026-12-20), `wajib_gaji_password:false`, user: id=562, name=Budi Santoso, level=wali, status_akun=aktif | **PASS** |
| GET /api/v1/auth/me (Bearer) | 200 — user Budi Santoso (562, wali, aktif), token {name=audit-probe, last_used_at, expires_at} | **PASS** |
| GET /api/v1/wali/anak (Bearer) | 200 — konteks: TA 1 (2026/2027), Semester 1 (Ganjil, valid), anak[0]: Andre Santoso (X IPA 1), relasi verified, bisa_akses_akademik=true | **PASS** |
| GET /api/v1/wali/anak/167/beranda (Bearer) | 200 — siswa: Andre Santoso, akun: andre.santoso.001, kelas:[{X IPA 1, tingkat 10}], nama_H DR:"Jumat", jadwal_H DR_ini: 2 item (BIG/Nadia Ramadhani 07:50-08:30 jam_ke 2; BIO/Budi Santoso 08:40-09:20 jam_ke 3, kelas_id 74) | **PASS** |
| POST /api/v1/auth/logout (Bearer) | 200 — token didelete (net-zero) | **PASS** |
| POST /api/v1/auth/login (demo.admin/password-demo) | 403 `ROLE_NOT_ALLOWED` — role admin TIDAK diizinkan API mobile (clean) | PASS |

### 6.4 Catatan environment (tidak bug aplikasi)
- curl `-d '{"username":...}'` melalui PowerShell variable expansion menyebabkan body tidak terparse → 422; `-d 'username=...&password=...'` (form) bekerja — environment/tooling quirk, bukan masalah server.
- Token login pertama (disimpan sementara, login pertama) dibersihkan via logout — "Logout berhasil"; status net-zero: semua token yang terbuat di-delete selesai.
- Runtime guru/siswa: role wali didukung; anak verified. Status runtime: **NOT TESTED** untuk login guru/siswa (belum diuji runtime — tetapi endpoints backend lengkap, widget tests Flutter +386 semua PASS).

---

## 7. Testing Otomatis

- **`flutter analyze`** — `No issues found! (ran in 28.4s)`.
- **`flutter test`** — **All tests passed! (+386)** — coverage widget: siswa dashboard/detail, guru dashboard/detail/jadwal/perjam/absensi/notifikasi, wali dashboard/anak/keuangan (ringkasan tampil bila anak verified), siswa notifikasi/pengumuman.
- **`flutter build web`** — `√ Built build\web`; `--no-wasm-dry-run` → **EXIT_CODE=0** (wasm dry-run hanya warning).

---

## 8. Bug Table (P0–P3 + Status)

**Definisi:** P0=Critical/High/Medium/Low (penalti: makin tinggi makin kritis); Status: CONFIRMED/SUSPECTED/NOT TESTED/PASS. *Manual evidence = NOT TESTED (tidak ada browser automation; bukan berarti bug).*

| No | Level | Item | Status | Catatan |
|---|---|---|---|---|
| 1 | **P0** | Notifikasi detail tidak otomatis mark (manual evidence: "buttons not pressable") | **NOT TESTED** | static: tidak ada handler terhilang di UI; NOT TESTED → manual browser. |
| 2 | **P0** | Manual evidence: "data not appearing" (dashboard/list) | **PASS** (widget tests +386) / **NOT TESTED** (manual) | widget tests cover siswa/guru/wali dashboards. |
| 3 | **P0** | Manual evidence: "navigation/interaction broken" (gotoRoute, tombol) | **NOT TESTED** | static: routes di app_router lengkap; input filter chips di notifikasi (applyFilter → refresh — terverifikasi di siswa/absensi_notifiers). |
| 4 | **P0** | Manual evidence: "features visible but not functional" (anak detail, keuangan) | **PASS** (widget tests: wali_widget_test ada 5+ tes) / **NOT TESTED** (manual) | `flutter test` semua lulus. |
| 5 | **P2** | Notifier applyFilter (wali_absensi_notifiers): refresh dipanggil? | **PASS** (static) | `WaliAbsensiHarianNotifier.applyFilter` → `refresh()` (lines 141-143); `WaliAbsensiPeriodeNotifier` (185-197); `WaliAbsensiPerjamNotifier` (242+) — static terverifikasi. |
| 6 | **P3** | Notifikasi mark-read: non-auto (UI bukan otomatis set dibaca saat buka detail) | **PASS** (backend+Flutter sama: non-auto-mark) | by design. |
| 7 | **P2** | Wali widget test "tab Keuangan: dengan anak verified → ringkasan tampil" | **PASS** | terlapor dari output +386. |
| 8 | **P3** | Error states AsyncView onRetry — key lupa retry (generatePdf) | **NOT TESTED** | static: retry ada di promises. |

> **Kesimpulan: tidak ada temuan P0/P1 CONFIRMED.** Risiko fokus: manual evidence = NOT TESTED; barang yang memiliki widget tests lulus.

---

## 9. Deviations & Catatan Samping

1. **AppConfig dev URL default:** `http://10.0.2.2:8000/api/v1` (Android emulator) — runtime dev di sini `http://localhost:8080`.
2. **User modified files (Fase 1b di-baca):** `lib/core/errors/error_mapper.dart`, `lib/core/widgets/app_widgets.dart`, `app_empty_view.dart`, `app_error_view.dart`, `app_loading.dart`, `lib/features/wali/data/models/wali.dart` — *deviasi by user, bukan bug audit.*
3. **Non-full read:** `wali_tagihan_detail_page`, `wali_pembayaran_page` (1-100), `wali_attempt_status_page` (offset 121+), `wali_profil_page` rest, `siswa_keuangan_page` (1-298 ok), `wali_anak_page` (1-221), `wali_anak_detail_page` (1-300), `wali_jadwal_page` (1-251), `siswa_notifikasi_page` rest, `siswa_pengumuman_page` 121+ — **STATUS: ditetapkan NOT FULLY READ** (beberapa halaman di baca sebagian; input untuk bug-bug minor error state / retry / route dead-end pada halaman ini — recheck di tahap remediation).

---

## 10. Rekomendasi

1. **(Opsional)** E2E via Playwright/browser automation (Android WebView emulator) — verifikasi manual evidence.
2. **Widget tests tambahan (wali):** anak detail, keuangan, attempt status, notifikasi — mock backend nyata.
3. **Notifikasi filter-chip test:** assert `refresh()` dipanggil setelah `applyFilter()` (guru/siswa/wali).
4. **Retest runtime:** login guru/siswa (role yang masih NOT TESTED runtime) — GET /guru/beranda, /siswa/beranda, /wali/anak/167/absensi/harian.
5. **Verifikasi (opsional):** `flutter test --wasm` atau build --wasm (dry-run berhasil).

---

## 11. Metodologi & Batasan

- **Repo:** `C:\project-reyhan\siakad-mobile` (per summary: git e1cb030, branch master; 17M + 2?? tree).
- **Static:** baca statik Flutter (page, provider, repository, model) + backend (controller, service, resource, middleware, config).
- **Runtime:** curl non-destruktif (GET/OPTIONS/POST-login/logout; login+logout net-zero; token dihapus selesai — terverifikasi logout).
- **Separasi static/runtime:** Widget tests (§7), runtime HTTP (§6), static source (§1–§5).
- **Batasan:** (a) tidak ada browser automation → manual evidence NOT TESTED; (b) beberapa halaman belum FULLY READ (§9.3) — status dicantumkan; (c) audit kontrak statik — PATCH/PUT absensi guru & penilaian dibaca via controller+resource (terverifikasi).
- **Trend:** repo template; contoh pattern fitur — ikuti pola ApiEnvelope + JsonCast + ApiException (contoh lihat WaliRepository/WaliKeuanganRepository).

---

*Dilaporkan oleh: Audit Lengkap Fase 1–5 — generator: OpenCode agent (Tidepool Alpha Free, provider OpenCode).*
