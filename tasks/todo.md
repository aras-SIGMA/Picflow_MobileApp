# Task List — Sisa Fitur PicFlow Mobile

Rencana lengkap dan keputusan arsitektur: `tasks/plan.md`.
Verifikasi standar setiap task: `flutter analyze` + `flutter test` (Flutter), `npm test` (backend).

---

## Phase 1: Logout server & admin kategori

### [x] Task 1: Wire logout ke server
**Description:** Panggil `POST /auth/logout` sebelum token lokal dihapus; tetap logout secara lokal bila request gagal.
**Acceptance criteria:**
- [ ] Konstanta `authLogout` dan `AuthService.logout()` memanggil endpoint dengan `auth: true`, lalu menghapus token lokal.
- [ ] `AuthNotifier.logout()` berpindah ke `AuthStatus.unauthenticated`.
- [ ] Test: endpoint dipanggil sekali dan token tetap terhapus saat server error.
**Verification:** [ ] `flutter analyze` [ ] `flutter test test/auth_logout_test.dart`
**Dependencies:** None
**Files:** `lib/utils/constants.dart`, `lib/services/auth_service.dart`, `lib/providers/auth_provider.dart`, `test/auth_logout_test.dart`
**Scope:** S

### [x] Task 2: Service + state kategori untuk operasi admin
**Description:** CRUD kategori admin di service + notifier dengan refresh dan propagasi error backend.
**Acceptance criteria:**
- [ ] `createCategory`, `updateCategory`, `deleteCategory` memakai body `{ name }` dan endpoint `POST/PUT/DELETE /categories/:id`.
- [ ] Notifier punya daftar, loading, error, dan `refresh()` setelah mutasi.
- [ ] Error 404/409/403 backend diteruskan apa adanya.
**Verification:** [ ] `flutter analyze` [ ] `flutter test test/categories_provider_test.dart`
**Dependencies:** None
**Files:** `lib/utils/constants.dart`, `lib/services/category_service.dart` (baru), `lib/providers/categories_provider.dart`, `test/categories_provider_test.dart`
**Scope:** M

### [x] Task 3: Layar kelola kategori admin + pintu masuk dari profil
**Description:** Daftar kategori, form tambah/sunting, konfirmasi hapus, error 409, pintu masuk khusus admin.
**Acceptance criteria:**
- [ ] Form nama validasi lokal minimal 1 karakter bukan whitespace.
- [ ] Hapus memakai dialog konfirmasi; 409 ditampilkan tanpa mengosongkan daftar.
- [ ] "Kelola Kategori" hanya muncul saat `user.isAdmin == true`.
**Verification:** [ ] `flutter analyze` [ ] `flutter test test/widget_test.dart`
**Dependencies:** Task 2
**Files:** `lib/screens/admin/category_management_screen.dart` (baru), `lib/screens/profile/profile_screen.dart`, `test/widget_test.dart`
**Scope:** M

### [x] Checkpoint 1
- [ ] `flutter analyze` bersih, `flutter test` lolos
- [ ] Alur logout dan CRUD kategori bekerja end-to-end
- [ ] Review human sebelum lanjut

---

## Phase 2: Edit profil & avatar

### [x] Task 4: Service update profil + upload avatar
**Description:** `updateProfile` dan `uploadProfilePicture` sesuai kontrak `PUT /auth/profile` dan `PUT /auth/profile-picture`.
**Acceptance criteria:**
- [ ] Update profil mengirim hanya field yang diisi; `data` dipetakan ke `UserModel`.
- [ ] Upload memakai field `image`, ekstensi/MIME diizinkan, batas 25 MB divalidasi client.
- [ ] Error validasi/`409 Username already taken` diteruskan.
**Verification:** [ ] `flutter analyze` [ ] `flutter test test/profile_update_test.dart`
**Dependencies:** None
**Files:** `lib/utils/constants.dart`, `lib/services/auth_service.dart`, `test/profile_update_test.dart`
**Scope:** S

### [x] Task 5: UI edit profil & pilih avatar dengan validasi
**Description:** Sheet edit profil dari kartu profil, pilih gambar via `image_picker`, validasi lokal identik dengan backend.
**Acceptance criteria:**
- [ ] `full_name` ≤ 100, `bio` ≤ 500, `username` 3–30 dan `[a-zA-Z0-9_]`.
- [ ] `authProvider` diperbarui dan avatar tampil tanpa logout.
- [ ] Pilihan avatar yang dibatalkan tidak ter-upload.
**Verification:** [ ] `flutter analyze` [ ] `flutter test test/widget_test.dart`
**Dependencies:** Task 4
**Files:** `lib/widgets/edit_profile_sheet.dart` (baru), `lib/providers/auth_provider.dart`, `lib/screens/profile/profile_screen.dart`, `test/widget_test.dart`
**Scope:** M

### [x] Checkpoint 2
- [ ] `flutter analyze` bersih, `flutter test` lolos
- [ ] Simpan profil + ganti avatar terverifikasi manual

---

## Phase 3: Moderasi admin

### [x] Task 6: Kontrol moderasi admin untuk foto & komentar
**Description:** Tombol hapus admin pada detail foto dan komentar + audit kontrol kritik yang sudah ada.
**Acceptance criteria:**
- [ ] Tombol hanya muncul untuk `user.isAdmin`, ada dialog konfirmasi.
- [ ] Delete menginvalidasi provider terkait; counter/daftar tersegar.
- [ ] Audit `CritiqueSection`: admin masih bisa hapus, non-admin tidak mendapat kontrol.
**Verification:** [ ] `flutter analyze` [ ] `flutter test test/widget_test.dart`
**Dependencies:** None (bisa paralel dengan Phase 1–2)
**Files:** `lib/screens/photo_detail/photo_detail_screen.dart`, `lib/widgets/comment_section.dart`, `lib/widgets/critique_section.dart`, `test/widget_test.dart`
**Scope:** M

### [x] Checkpoint 3
- [ ] `flutter analyze` bersih, `flutter test` lolos
- [ ] Uji manual sebagai admin dan sebagai user biasa

---

## Phase 4: Pencarian server-side

### [x] Task 7: Backend terima parameter `q`, `gear`, `sort`
**Description:** Controller/model `GET /photos` membaca parameter baru dengan sort whitelist; parameter lama tetap kompatibel.
**Acceptance criteria:**
- [ ] `q`, `gear`, `sort` dibaca; `sort` dibatasi `newest|popular|most_commented`.
- [ ] `queryFeed` mengaplikasikan filter/sort tanpa merusak `feed=explore|following|my`.
- [ ] OpenAPI diperbarui.
**Verification:** [ ] `npm test` di backend
**Dependencies:** None (backend)
**Files:** `backend/controllers/photoController.js`, `backend/models/photoModel.js`, `backend/docs/openapi.json`
**Scope:** M

### [x] Task 8: Flutter pakai parameter server dengan fallback client-side
**Description:** Kirim parameter baru dari `getPhotos`, tetap bekerja bila backend belum mendukung.
**Acceptance criteria:**
- [ ] Parameter `q`, `gear`, `sort` dikirim saat tersedia.
- [ ] Fallback filter lokal tetap berfungsi.
- [ ] Test membuktikan parameter diteruskan dan urutan hasil benar.
**Verification:** [ ] `flutter analyze` [ ] `flutter test test/search_filters_test.dart`
**Dependencies:** Task 7
**Files:** `lib/services/photo_service.dart`, `lib/providers/feed_provider.dart`, `lib/providers/search_provider.dart`, `test/search_filters_test.dart`
**Scope:** M

### [x] Checkpoint 4
- [ ] `npm test`, `flutter analyze`, `flutter test` lolos
- [ ] Hasil server vs fallback lokal konsisten

---

## Phase 5: Refresh token

### [x] Task 9: Daftarkan route `POST /auth/refresh` di backend
**Description:** Daftarkan controller refresh yang sudah ada agar tidak 404.
**Acceptance criteria:**
- [ ] 200 `{ message: "Session refreshed" }` dengan cookie valid; 401 tanpa/kedaluwarsa.
- [ ] Endpoint lain tidak berubah.
**Verification:** [ ] `npm test`
**Dependencies:** None (backend)
**Files:** `backend/routes/authRoutes.js`
**Scope:** XS

### [x] Task 10: Refresh-and-retry sekali kali di `ApiService`
**Description:** 401 memicu satu refresh lalu satu retry; SSE dikecualikan.
**Acceptance criteria:**
- [ ] Tepat satu refresh + satu retry per 401; kegagalan kedua melempar 401.
- [ ] Tidak ada loop; refresh gagal mengembalikan error asli.
- [ ] Test `MockClient` membuktikan urutan request.
**Verification:** [ ] `flutter analyze` [ ] `flutter test test/api_service_test.dart`
**Dependencies:** Task 9
**Files:** `lib/services/api_service.dart`, `lib/services/auth_service.dart`, `lib/providers/auth_provider.dart`, `test/api_service_test.dart`
**Scope:** M

### [x] Checkpoint 5
- [ ] `npm test` dan `flutter test` lolos
- [ ] Tidak ada retry loop pada 401 maupun SSE

---

## Phase 6: Fitur besar (blocker)

### [x] Task 11: Video — schema & model backend
**Acceptance criteria:** [x] skema disetujui di PRD US-10 [x] model sesuai kontrak [x] upload gambar existing tidak berubah [x] keputusan dicatat di PRD
**Verification:** [x] `npm test` [x] `node --test test/video.test.mjs`
**Dependencies:** Keputusan produk (disetujui 17 Des 2026)
**Files:** `.md/DB/schema.md`, `backend/models/videoModel.js` (baru), `.md/PRD/PRD.md`, `backend/models/photoModel.js`
**Scope:** M

### [x] Task 12: Video — endpoint upload + integrasi mobile
**Acceptance criteria:** [x] upload video + poster frame [x] feed/detail memutar video [x] `npm test` & `flutter test` lolos
**Verification:** [x] `npm test` [x] `node --test test/video.test.mjs` [x] `flutter test`
**Dependencies:** Task 11
**Files:** `backend/middleware/uploadMiddleware.js`, `backend/middleware/videoSignature.js`, `backend/middleware/errorHandler.js`, `backend/routes/photoRoutes.js`, `backend/controllers/photoController.js`, `backend/docs/openapi.json`, `lib/models/photo_model.dart`, `lib/services/photo_service.dart`, `lib/providers/upload_provider.dart`, `lib/screens/upload/upload_photo_screen.dart`, `lib/widgets/video_player_widget.dart` (baru), `lib/widgets/photo_card.dart`, `lib/screens/photo_detail/photo_detail_screen.dart`
**Scope:** L — dipecah menjadi 8 commit atomik

### [ ] Task 13: Push notification — device token & dispatch backend **[BLOCKED]**
**Acceptance criteria:** [ ] endpoint token + hapus saat logout [ ] event memicu push tanpa ubah SSE [ ] keputusan vendor dicatat
**Verification:** [ ] `npm test` [ ] uji push perangkat
**Dependencies:** Keputusan produk + kredensial FCM
**Files:** `backend/models/deviceTokenModel.js` (baru), `backend/controllers/notificationController.js` (baru), `backend/routes/userRoutes.js`, `backend/lib/realtime.js`
**Scope:** L — pecah lagi saat dimulai

### [ ] Task 14: Push notification — klien FCM Flutter **[BLOCKED: Task 13]**
**Acceptance criteria:** [ ] token didaftarkan saat login & dihapus saat logout [ ] notifikasi muncul background/terminated [ ] analyze & test lolos
**Verification:** [ ] `flutter analyze` [ ] `flutter test` [ ] uji perangkat
**Dependencies:** Task 13
**Files:** `pubspec.yaml`, `lib/main.dart`, `lib/services/push_service.dart` (baru), `lib/providers/auth_provider.dart`, `test/widget_test.dart`
**Scope:** L — pecah lagi saat dimulai

### [x] Checkpoint 6 (video)
- [x] Konfirmasi produk tertulis di PRD sebelum Task 11–12 dimulai
- [x] `npm test`, `flutter analyze`, `flutter test` lolos (49 test Flutter)
- [ ] Task 13–14 (push FCM) masih tertahan: butuh keputusan vendor + kredensial

---

## Deferred (belum jadi task, butuh spesifikasi)
- Bookmark/save, report, messaging, forgot password, email verification, OAuth — tidak ada backend/PRD.
- Lihat `tasks/plan.md` → **Open Questions** untuk keputusan yang harus diambil human.
