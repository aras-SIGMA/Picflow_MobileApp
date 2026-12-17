# Implementation Plan: Sisa Fitur PicFlow Mobile

## Overview
Rencana ini mencakup seluruh fitur yang masih akan diimplementasikan setelah sesi terakhir (kritik 4 pilar dan notifikasi SSE sudah selesai). Fitur dibagi menjadi enam fase berdasarkan kesiapan backend dan dependensi. Fase 1–3 bisa langsung dikerjakan karena backend sudah menyediakan endpoint-nya. Fase 4–5 memerlukan perubahan backend kecil terlebih dahulu. Fase 6 berisi fitur besar yang masih memerlukan keputusan produk. Item tanpa spesifikasi yang cukup (bookmark, report, messaging, dll.) sengaja tidak dijadikan task—lihat **Open Questions**.

## Architecture Decisions
- **Backend sebagai sumber kebenaran kontrak.** Mobile tidak mengarang field; model/respons mengikuti controller backend yang sudah ada.
- **Role admin hanya untuk menampilkan kontrol.** Backend melakukan re-query role dari tabel `profiles` (`authMiddleware.js:13-23`), jadi `user.isAdmin` di UI tidak pernah dipakai untuk otorisasi.
- **Slicing vertikal.** Setiap task menghasilkan satu alur yang bisa dipakai dan diuji (service + state + UI + test), bukan "semua service dulu, baru semua UI".
- **Pertahankan pola yang ada:** Riverpod `StateNotifierProvider`/`FutureProvider`, `ApiService` untuk HTTP, `StorageService` untuk JWT, `flutter_secure_storage`, `image_picker`, `AppColors`/`AppTypography`.
- **Commit atomik per task** ke `develop`, dengan `flutter analyze` dan `flutter test` hijau sebelum push. Backend memakai `npm test` (`node --test test/security.test.mjs`).
- **Pencarian server-side dengan fallback client-side.** Backend menerima `q`/`gear`/`sort` (Fase 4); filter lokal tetap dipakai untuk server lama.

## Task List

### Phase 1: Logout server & admin kategori
- [x] **Task 1** — Wire logout ke server (`POST /auth/logout`).
- [x] **Task 2** — Service + state kategori untuk operasi admin.
- [x] **Task 3** — Layar kelola kategori admin + pintu masuk dari profil.

**Checkpoint 1 (setelah Task 1–3)**
- [x] `flutter analyze` bersih, `flutter test` lolos.
- [x] Logout memanggil endpoint server lalu menghapus token lokal.
- [x] Admin bisa create/edit/delete kategori; non-admin tidak melihat pintu masuknya.

### Phase 2: Edit profil & avatar
- [x] **Task 4** — Service update profil + upload avatar.
- [x] **Task 5** — UI edit profil & pilih avatar dengan validasi.

**Checkpoint 2 (setelah Task 4–5)**
- [x] `flutter analyze` bersih, `flutter test` lolos.
- [x] Perubahan nama/bio/username dan avatar tampil setelah disimpan.

### Phase 3: Moderasi admin
- [x] **Task 6** — Kontrol moderasi admin untuk foto & komentar (+ audit kritik).

**Checkpoint 3 (setelah Task 6)**
- [x] `flutter analyze` bersih, `flutter test` lolos.
- [x] Admin bisa menghapus foto/komentar orang lain; role biasa tidak melihat tombolnya.

### Phase 4: Pencarian server-side
- [x] **Task 7** — Backend terima parameter `q`, `gear`, `sort` pada `GET /photos`.
- [x] **Task 8** — Flutter pakai parameter server dengan fallback client-side.

**Checkpoint 4 (setelah Task 7–8)**
- [x] `npm test` di backend lolos; `flutter analyze` + `flutter test` lolos.
- [x] Hasil pencarian/urutan sama antara filter server dan fallback lokal.

### Phase 5: Refresh token
- [x] **Task 9** — Daftarkan route `POST /auth/refresh` di backend.
- [x] **Task 10** — Refresh-and-retry sekali kali di `ApiService` untuk 401.

**Checkpoint 5 (setelah Task 9–10)**
- [x] `npm test` dan `flutter test` lolos.
- [x] 401 memicu satu refresh + satu retry; tidak ada loop, SSE tidak ikut di-refresh.

### Phase 6: Fitur besar (butuh keputusan / blocker)
- [x] **Task 11** — Video: schema & model backend. **(keputusan produk disetujui 17 Des 2026)**
- [x] **Task 12** — Video: endpoint upload + integrasi mobile.
- [ ] **Task 13** — Push notification: device token & dispatch backend. **[BLOCKED: keputusan produk]**
- [ ] **Task 14** — Push notification: klien FCM Flutter. **[BLOCKED: Task 13]**

**Checkpoint 6 (video)**
- [x] Video tidak dikerjakan sebelum keputusan produk tertulis di PRD.
- [x] `npm test` dan `flutter test` lolos; upload & pemutaran video terverifikasi.
- [ ] Push FCM masih menunggu keputusan vendor + kredensial; tidak dimulai tanpa konfirmasi.

## Detail Task

### Task 1: Wire logout ke server
**Description:** `AuthNotifier.logout()` saat ini hanya memanggil `storageService.deleteToken()`. Tambahkan panggilan ke `POST /auth/logout` sebelum token lokal dihapus, dengan penanganan kegagalan yang tetap mengeluarkan user secara lokal.

**Acceptance criteria:**
- [ ] Konstanta `authLogout` ada dan `AuthService.logout()` memanggil endpoint dengan `auth: true`, lalu tetap menghapus token lokal meskipun request gagal.
- [ ] `AuthNotifier.logout()` menunggu service selesai dan berpindah ke `AuthStatus.unauthenticated`.
- [ ] Test membuktikan endpoint dipanggil sekali dan token tetap terhapus saat server error.

**Verification:** `flutter analyze`; `flutter test test/auth_logout_test.dart`; manual: logout dari ProfileScreen kembali ke login.

**Dependencies:** None

**Files likely touched:** `lib/utils/constants.dart`, `lib/services/auth_service.dart`, `lib/providers/auth_provider.dart`, `test/auth_logout_test.dart`

**Estimated scope:** S (4 file)

---

### Task 2: Service + state kategori untuk operasi admin
**Description:** Tambahkan metode CRUD admin pada layer service dan notifier kategori agar daftar kategori bisa dimutasi dan di-refresh setelah perubahan.

**Acceptance criteria:**
- [ ] `CategoryService` punya `createCategory`, `updateCategory`, `deleteCategory` dengan body `{ name }` dan endpoint `POST /categories`, `PUT /categories/:id`, `DELETE /categories/:id`.
- [ ] Notifier kategori menyimpan daftar + loading/error, serta `refresh()` setelah create/update/delete.
- [ ] Pesan error backend diteruskan: `404 Category not found`, `409 Data already exists`, `409 Category is still used by photos`, `403 Admin access required`.

**Verification:** `flutter analyze`; `flutter test test/categories_provider_test.dart`.

**Dependencies:** None

**Files likely touched:** `lib/utils/constants.dart`, `lib/services/category_service.dart` (baru), `lib/providers/categories_provider.dart`, `test/categories_provider_test.dart`

**Estimated scope:** M (4 file)

---

### Task 3: Layar kelola kategori admin + pintu masuk dari profil
**Description:** Bangun layar yang menampilkan daftar kategori dengan form tambah/sunting, konfirmasi hapus, dan penanganan error 409. Pintu masuk hanya muncul untuk `user.isAdmin`.

**Acceptance criteria:**
- [ ] Layar menampilkan nama + slug kategori, form nama dengan validasi lokal minimal 1 karakter bukan whitespace, tombol Sunting/Hapus.
- [ ] Hapus menampilkan dialog konfirmasi; error `409` ditampilkan dalam SnackBar/teks tanpa mengosongkan daftar.
- [ ] Tombol "Kelola Kategori" hanya muncul di ProfileScreen saat `user.isAdmin == true`.

**Verification:** `flutter analyze`; `flutter test test/widget_test.dart`; manual: login sebagai admin, buka profil, kelola kategori.

**Dependencies:** Task 2

**Files likely touched:** `lib/screens/admin/category_management_screen.dart` (baru), `lib/screens/profile/profile_screen.dart`, `test/widget_test.dart`

**Estimated scope:** M (3 file)

---

### Task 4: Service update profil + upload avatar
**Description:** Tambahkan metode `AuthService.updateProfile({fullName, bio, username})` dan `uploadProfilePicture(File)` sesuai kontrak backend.

**Acceptance criteria:**
- [ ] `PUT /auth/profile` mengirim hanya field yang diisi; respons `data` dipetakan ke `UserModel`.
- [ ] `PUT /auth/profile-picture` memakai field multipart `image`, memvalidasi ekstensi/mime yang diizinkan dan batas 25 MB sebelum upload.
- [ ] Kesalahan `400` (validasi/format/size) dan `409 Username already taken` diteruskan sebagai pesan yang bisa ditampilkan.

**Verification:** `flutter analyze`; `flutter test test/profile_update_test.dart`.

**Dependencies:** None

**Files likely touched:** `lib/utils/constants.dart`, `lib/services/auth_service.dart`, `test/profile_update_test.dart`

**Estimated scope:** S (3 file)

---

### Task 5: UI edit profil & pilih avatar dengan validasi
**Description:** Tambahkan sheet edit profil yang dipicu dari kartu profil, termasuk ganti foto profil lewat `image_picker` (kamera/galeri) dan validasi lokal yang sama dengan backend.

**Acceptance criteria:**
- [ ] Validasi lokal: `full_name` ≤ 100, `bio` ≤ 500, `username` 3–30 dan hanya `[a-zA-Z0-9_]`.
- [ ] Setelah berhasil, data user di `authProvider` diperbarui dan avatar baru tampil tanpa logout.
- [ ] Pictured avatar yang dibatalkan tidak ter-upload; error ditampilkan di sheet.

**Verification:** `flutter analyze`; `flutter test test/widget_test.dart`; manual: edit bio, ganti avatar, pastikan tampil setelah simpan.

**Dependencies:** Task 4

**Files likely touched:** `lib/widgets/edit_profile_sheet.dart` (baru), `lib/providers/auth_provider.dart`, `lib/screens/profile/profile_screen.dart`, `test/widget_test.dart`

**Estimated scope:** M (4 file)

---

### Task 6: Kontrol moderasi admin untuk foto & komentar
**Description:** Tampilkan aksi hapus untuk admin pada detail foto dan daftar komentar, memanfaatkan endpoint DELETE yang sudah ada. Pastikan alur kritik admin tetap berfungsi.

**Acceptance criteria:**
- [ ] Tombol "Hapus (Admin)" hanya muncul saat `authState.user.isAdmin`, dengan dialog konfirmasi dan pesan `by_admin`.
- [ ] Penghapusan foto/komentar menginvalidasi provider terkait sehingga daftar dan counter segar.
- [ ] Audit `CritiqueSection`: admin tetap bisa menghapus kritik; tidak ada kontrol admin yang bocor ke non-admin.

**Verification:** `flutter analyze`; `flutter test test/widget_test.dart`; manual: sebagai admin hapus komentar dan foto orang lain; sebagai user biasa tombol tidak ada.

**Dependencies:** None (bisa paralel dengan Task 1–5)

**Files likely touched:** `lib/screens/photo_detail/photo_detail_screen.dart`, `lib/widgets/comment_section.dart`, `lib/widgets/critique_section.dart`, `test/widget_test.dart`

**Estimated scope:** M (4 file)

---

### Task 7: Backend terima parameter `q`, `gear`, `sort` pada `GET /photos`
**Description:** Tambahkan dukungan server-side untuk pencarian teks, filter gear, dan sorting agar daftar tidak perlu diambil seluruhnya lalu difilter di client.

**Acceptance criteria:**
- [ ] `photoController.getFeed` membaca `q`, `gear`, `sort`; nilai `sort` dibatasi ke whitelist (`newest`, `popular`, `most_commented`).
- [ ] `photoModel.queryFeed` mengaplikasikan filter/sort tanpa mengubah perilaku `feed=explore|following|my` yang ada.
- [ ] `npm test` lolos dan respons lama tetap kompatibel untuk request tanpa parameter baru.

**Verification:** `npm test` di `C:\Personal Project\picflow\backend`; update `docs/openapi.json` agar sesuai implementasi.

**Dependencies:** None (backend)

**Files likely touched:** `backend/controllers/photoController.js`, `backend/models/photoModel.js`, `backend/docs/openapi.json`

**Estimated scope:** M (3 file)

---

### Task 8: Flutter pakai parameter server dengan fallback client-side
**Description:** Sesuaikan `PhotoService.getPhotos` dan state feed/pencarian untuk mengirim parameter baru, dengan fallback ke filter lokal bila backend belum mendukung.

**Acceptance criteria:**
- [ ] `getPhotos` mengirim `q`, `gear`, `sort` saat tersedia.
- [ ] SearchScreen tetap berfungsi ketika backend lama dijumpai (respons 400/abaian parameter tidak merusak daftar).
- [ ] Test membuktikan parameter diteruskan dan filter lokal tetap menghasilkan urutan yang sama.

**Verification:** `flutter analyze`; `flutter test test/search_filters_test.dart`.

**Dependencies:** Task 7

**Files likely touched:** `lib/services/photo_service.dart`, `lib/providers/feed_provider.dart`, `lib/providers/search_provider.dart`, `test/search_filters_test.dart`

**Estimated scope:** M (4 file)

---

### Task 9: Daftarkan route `POST /auth/refresh` di backend
**Description:** Controller refresh sudah ada tetapi tidak terdaftar, sehingga web/mobile mendapat 404. Daftarkan route tanpa mengubah logika controller.

**Acceptance criteria:**
- [ ] `POST /api/auth/refresh` mengembalikan 200 `{ message: "Session refreshed" }` saat cookie refresh valid, 401 saat tidak ada/kedaluwarsa.
- [ ] `npm test` tetap lolos; tidak ada perubahan pada endpoint lain.

**Verification:** `npm test`; uji manual dengan cookie `picflow_refresh`.

**Dependencies:** None (backend)

**Files likely touched:** `backend/routes/authRoutes.js`

**Estimated scope:** XS (1 file)

---

### Task 10: Refresh-and-retry sekali kali di `ApiService`
**Description:** Tangani 401 pada request biasa dengan satu percobaan refresh lalu retry sekali. Jangan menerapkan ini ke SSE karena stream memakai token yang sudah ada.

**Acceptance criteria:**
- [ ] Satu 401 memicu tepat satu `POST /auth/refresh` dan satu retry; kegagalan kedua melempar `ApiException` 401.
- [ ] Tidak ada loop rekursif; refresh gagal langsung mengembalikan error asli.
- [ ] Test dengan `MockClient` membuktikan urutan request dan jumlah retry.

**Verification:** `flutter analyze`; `flutter test test/api_service_test.dart`; manual: expired token saat aplikasi aktif.

**Dependencies:** Task 9

**Files likely touched:** `lib/services/api_service.dart`, `lib/services/auth_service.dart`, `lib/providers/auth_provider.dart`, `test/api_service_test.dart`

**Estimated scope:** M (4 file)

---

### Task 11: Video — schema & model backend **[BLOCKED]**
**Description:** Siapkan penyimpanan metadata video (schema Supabase + model) sebelum endpoint dibuat. PRD saat ini secara eksplisit menyatakan video tidak didukung, jadi task ini tidak boleh dimulai tanpa keputusan produk.

**Acceptance criteria:**
- [ ] Skema video disetujui dan model serialisasi sesuai kontrak yang disepakati.
- [ ] Tidak ada perubahan pada alur upload gambar yang existing.
- [ ] Keputusan produk dicatat di `docs`/PRD sebelum implementasi.

**Verification:** `npm test`; review kontrak dengan human.

**Dependencies:** Keputusan produk (PRD)

**Files likely touched:** `backend/.md/DB/schema.md`, `backend/models/videoModel.js` (baru), `.md/PRD/PRD.md`

**Estimated scope:** M (3 file)

---

### Task 12: Video — endpoint upload + integrasi mobile **[BLOCKED]**
**Description:** Tambah upload video (field/mime/size baru, `resource_type: "video"` Cloudinary), endpoint feed, dan pemutar di mobile memakai `video_player` yang sudah terpasang.

**Acceptance criteria:**
- [ ] Upload menerima video dengan batas ukuran/jenis yang disetujui; thumbnail dihasilkan.
- [ ] Feed/detail bisa menampilkan dan memutar video tanpa mengganggu foto.
- [ ] `npm test` dan `flutter test` lolos.

**Verification:** `npm test`; `flutter test test/widget_test.dart`; manual upload + putar video.

**Dependencies:** Task 11

**Files likely touched:** `backend/middleware/uploadMiddleware.js`, `backend/routes/photoRoutes.js`, `backend/controllers/photoController.js`, `lib/screens/photo_detail/photo_detail_screen.dart`, `lib/widgets/video_player_widget.dart` (baru)

**Estimated scope:** L (5 file) — **perlu dipecah lagi saat dimulai**

---

### Task 13: Push notification — device token & dispatch backend **[BLOCKED]**
**Description:** Simpan token perangkat dan kirim notifikasi push pada event like/comment/critique/follow, melengkapi SSE yang hanya aktif saat aplikasi terbuka.

**Acceptance criteria:**
- [ ] Endpoint daftar/token perangkat terautentikasi; token bisa dihapus saat logout.
- [ ] Event-existing memicu push tanpa mengubah payload SSE.
- [ ] Keputusan vendor (FCM) dan izin notifikasi dicatat.

**Verification:** `npm test`; uji push ke perangkat uji.

**Dependencies:** Keputusan produk + kredensial FCM

**Files likely touched:** `backend/models/deviceTokenModel.js` (baru), `backend/controllers/notificationController.js` (baru), `backend/routes/userRoutes.js`, `backend/lib/realtime.js`

**Estimated scope:** L (4 file) — **perlu dipecah lagi saat dimulai**

---

### Task 14: Push notification — klien FCM Flutter **[BLOCKED]**
**Description:** Tambah dependency Firebase, minta izin notifikasi, daftarkan token ke backend, dan tangani pesan foreground/background.

**Acceptance criteria:**
- [ ] Token terdaftar setelah login dan dihapus saat logout.
- [ ] Notifikasi muncul saat aplikasi background/terminated.
- [ ] `flutter analyze` dan `flutter test` lolos.

**Verification:** `flutter analyze`; `flutter test`; uji push di emulator/perangkat.

**Dependencies:** Task 13

**Files likely touched:** `pubspec.yaml`, `lib/main.dart`, `lib/services/push_service.dart` (baru), `lib/providers/auth_provider.dart`, `test/widget_test.dart`

**Estimated scope:** L (5 file) — **perlu dipecah lagi saat dimulai**

---

## Risks and Mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| `POST /auth/logout` hanya menghapus cookie, tidak mencabut JWT | Medium | Tetap hapus token lokal; dokumentasikan bahwa Bearer lama masih valid sampai habis masa berlaku. |
| Kontrol admin di UI disalahartikan sebagai otorisasi | High | Backend selalu re-query role; UI hanya menyembunyikan tombol, bukan menggantikan pengecekan server. |
| Hapus kategori yang masih dipakai foto → 409 | Medium | Tampilkan pesan spesifik, jangan hapus dari daftar lokal sebelum server mengonfirmasi. |
| Upload avatar ditolak karena magic-byte mismatch | Medium | Validasi ekstensi + MIME + ukuran di client sebelum request; tampilkan pesan backend apa adanya. |
| Refresh 401 berulang / loop | High | Satu refresh + satu retry maksimal, skip jalur SSE, uji dengan `MockClient`. |
| Video bertentangan dengan PRD lama yang meniadakan video | Resolved | PRD US-10 disetujui 17 Des 2026 sebelum Task 11–12 dimulai; audio murni tetap tidak didukung. |
| Perubahan backend search merusak feed lama | Medium | Parameter baru opsional; default tetap `feed=explore`, uji regresi `npm test`. |

## Open Questions
- **Video: selesai.** Berdasarkan keputusan user 17 Des 2026, PRD US-10 menggantikan non-goal lama. Format mp4/mov/webm, maks 100 MB / 60 detik, feed yang sama dengan foto.
- Apakah notifikasi harus **push native (FCM)** atau cukup SSE saat aplikasi aktif? FCM memerlukan kredensial dan izin tambahan.
- Apakah mobile perlu **edit kategori** (backend punya `PUT`), sementara web hanya menyediakan create/delete? Rencana ini mengasumsikan ya.
- Bookmark/save, report, messaging, forgot password, email verification, dan OAuth **tidak memiliki backend maupun spesifikasi produk**. Belum dijadikan task; butuh keputusan scope terlebih dahulu.
- Apakah `PUT /auth/me` perlu dipakai mobile, atau cukup `PUT /auth/profile` keduanya sama? Rencana memakai `/auth/profile`.
