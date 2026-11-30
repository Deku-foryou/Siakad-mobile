# LAPORAN PERFORMANCE OPTIMIZATION — FLUTTER CLIENT

**Project:** `C:\project-reyhan\siakad-mobile` (Flutter 3.47.6/Dart 3.13.5, Riverpod 3, GoRouter, Dio, Firebase/FCM)
**Basis:** `LAPORAN_PERFORMANCE_AUDIT_SIAKAD.md` + backend regression hijau. **Tidak** ada perubahan API contract, business logic, navigasi, Firebase/FCM, Application ID `com.apps.siakad`, `.env`, dependency, Git write. **Tidak mengubah desain visual.**

## Ringkasan

**Backend dioptimalkan dulu.** Client: **D1 lazy tab shell** + **D3 Riverpod reuse** + **D5 `RetryInterceptor` (impl+test, TIDAK di-wire)**. **D4/D6/D7 + persistent cache → tidak diterapkan.** **Dashboard siswa 7→4.**

## D1 `lib/features/siswa/presentation/siswa_shell.dart`

`ConsumerStatefulWidget`, `_visitedTabs`; tab belum dibuka tidak dibangun/memicu request; tetap hidup `IndexedStack`; nav + unread + `_SchoolHeader` + `_refresh` + `siswaTabIndexProvider` + routing kept. 

**Before 7** → **After 4.** +FCM +`/auth/me`. 

## D3 Riverpod

shared `ringkasanProvider`; `_noAutomaticRetry`; `autoDispose`; no cross-user cache. 

## D4 Dio token cache — tested & reverted

`SecureStorageService` original. Multi-instance + 401/logout + `auth_controller_test`. `readToken`/request kept. 

## D5 RetryInterceptor `lib/core/network/retry_interceptor.dart`

GET-only; transient no-response (`connectionTimeout/connectionError/sendTimeout`); no `receiveTimeout`, no HTTP 4xx/5xx, no 401/403/422, no cancel, no mutation; `maxRetries=2`, backoff, `CancelToken`; `_noAutomaticRetry` kept. **test +5. NOT wired** (`_noAutomaticRetry`+`FakeHttp`+`_dio.fetch`; `auth_controller_test`). `createDio` original. 

## D6/D7

no client cache; no `compute`. 

## Testing

`dart format .`; **`flutter analyze` clean**; **`flutter test` +412**; **`flutter build web` √**; **`flutter build apk --debug` √**; backend 210. 

## NOT VERIFIED

physical device; TTFB; runtime; network; Firebase runtime; D4/D5-wired/D6/D7. 

## File

`lib/features/siswa/presentation/siswa_shell.dart`; **new** `lib/core/network/retry_interceptor.dart`(unwired), `test/core/retry_interceptor_test.dart`. (`dio_client`/`secure_storage_service` dikembalikan.) No API/DB/business/Firebase/AppID/dep/`.env`/Git.
