# PROGRESS.md — Log Progres AkarSaku

> **Instruksi untuk Agent (Antigravity):** Perbarui file ini setiap akhir sesi kerja. Catat apa yang sudah selesai, keputusan teknis penting, *blocker* (jika ada), dan langkah pertama untuk sesi berikutnya.

---

## Status Terkini
- **Fase Aktif:** Semua fitur inti Fase 0–5 selesai (100% data nyata user di named database Firestore `akarsaku` dalam project `akarcode-studio`)
- **Sisa Eksternal (oleh user):** Deploy `firestore.rules` ke database `akarsaku` + aktifkan MFA di Firebase Console (`0.5`), dan sampel PDF asli 5 bank sisa (`1.3`: Mandiri, BNI, SeaBank, Superbank, Jenius).
- **Kesehatan Build:** ✅ `dart format` bersih · ✅ `flutter analyze` 0 isu · ✅ `flutter test` 117 lulus (termasuk 360px & Privacy Mode) · ✅ uji `firestore.rules` 10 lulus (emulator) · APK/iOS CI GitHub

---

## Ringkasan Progres per Fase
| Fase | Status | Catatan |
|---|---|---|
| **Fase 0:** Fondasi, Keamanan & Design System | 🟡 Hampir selesai | Login + sinkron Firestore jadi; sisa: deploy rules & MFA di console |
| **Fase 1:** Unified Capture Engine (<3 dtk & 8 Parser) | 🟡 Berjalan | Sisa: 1.3 parser bank (butuh sampel PDF asli) |
| **Fase 2:** Layar Hari Ini (Home Bento) | ✅ Selesai | Data tersinkron Firestore bila Firebase dikonfigurasi |
| **Fase 3:** Dompet, Kartu Visual & Kartu Kredit | ✅ Selesai | Net Worth multi-kurs Frankfurter+manual, wallpaper kartu, Cocokkan Saldo, Smart Panel CC |
| **Fase 4:** Komitmen, Budget & Tabungan | ✅ Selesai | Recurring otomatis, Budget + notif 09:00, Runway, PYF, Wishlist, Tantangan 7 Hari |
| **Fase 5:** Bedah Pengeluaran, Laporan PDF & Polish | ✅ Selesai | Analitik 6 bln + Heatmap 30 hr, Bedah Bocor + Slider, PDF/CSV, Backup AES-256-GCM |

---

## Log Sesi

### 2026-12-08 — Fase 4 & Fase 5 Selesai + CRUD Firestore Lengkap (Data Nyata User)
- **Selesai:**
  - `firebase.json` dibersihkan agar hanya menarget named database `akarsaku` di project `akarcode-studio` (tanpa app ID hardcoded).
  - `FinanceChange`, `FirestoreFinanceStore`, dan `FinanceNotifier` diperluas dengan CRUD penuh (`addCommitment`, `processDueRecurringCommitments`, `upsertBudget`, `addGoal`, `contributeGoal`, `restoreFromBackup`) yang tersinkron ke Firestore `users/{uid}/**` (100% data nyata user, nol data mockup).
  - **Fase 4 (`4.1`–`4.3`):** `RecurringCommitmentService`, `BudgetEvaluator`, `SavingsImpulseService`, `ImpulseBrakeNotifier` (Wishlist Masa Tunggu & Tantangan Hemat 7 Hari), modal tambah Komitmen/Budget/Goal, serta notifikasi lokal H-1/hari-H jam 09:00 & alert budget 80%/100% terhubung ke data nyata.
  - **Fase 5 (`5.1`–`5.4`):** `AnalyticsService` (filter bulan, rasio Kebutuhan/Keinginan/Tabungan, grafik Cashflow & Net Worth 6 bulan, Heatmap 30 hari), `LeakDetectorService` (Latte Factor, kenaikan langganan, pola larut malam/mood, Slider Skenario Pemangkasan), `ReportExportService` (Laporan PDF Bulanan via Syncfusion PDF + Ekspor CSV), dan `EncryptedBackupService` (`AES-256-GCM` + `PBKDF2-HMAC-SHA256`).
  - Unit test baru di `test/features/commitments/fase4_services_test.dart` dan `test/features/insights/fase5_services_test.dart`.
- **Verifikasi:** `dart format` bersih, `flutter analyze` 0 isu, `flutter test` 117/117 lulus (termasuk 360px miliaran & Privacy Mode).

### 2026-12-08 — Mulai dari nol (tanpa data contoh) + siap impor PDF
- **Selesai:** Data contoh dihapus dari app (hanya dipakai test). Onboarding profil `/mulai` untuk user baru (dokumen `users/{uid}` belum ada). Kartu *Mulai pakai AkarSaku* di Hari Ini. Impor PDF: opsi "Otomatis sesuai bank" mencocokkan rekening via `bankCode` + 4 digit terakhir, atau membuat rekening baru (saldo awal dari e-statement) saat disimpan; prompt password untuk PDF terkunci; daftar bank didukung diambil dari registry parser. Skeleton saat data Firestore belum termuat. Firebase bisa diinisialisasi dari config native (`flutterfire configure`) tanpa `--dart-define`.
- **Perbaikan CI:** plugin google-services Android hanya aktif bila `google-services.json` ada; CI iOS membuat placeholder `GoogleService-Info.plist`; folder `ios/build` dikeluarkan dari git.
- **Berikutnya:** logo/ikon app (menunggu referensi dari user), uji di perangkat dengan e-statement asli.

### 2026-12-06 — Fase 3 Selesai (Dompet, Kurs, Rekonsiliasi & Smart Panel CC)
- **Selesai:**
  - `3.1`: `ExchangeRateNotifier` + `FrankfurterClient` (cache lokal 24 jam via `SharedPreferences`, fallback offline, opsi kurs manual override per mata uang, konversi Net Worth multi-mata uang integer murni) + `ExchangeRateSheet`.
  - `3.2`: `Account.cardWallpaper` (pola `waves`/`grid`/`topo` + pilih foto lokal via `FilePicker`) + `CardCustomizeSheet` (tema warna, wallpaper, nomor samaran, expiry).
  - `3.3`: `ReconciliationService` + `FinanceNotifier.reconcileAccount` (sinkron Firestore) + `ReconcileBalanceSheet` (selisih real-time, opsi transaksi penyesuaian otomatis, skor kelengkapan 100%).
  - `3.4`: `CreditCardAnalytics` + `CreditCardSmartPanel` (sisa cap reward, jatuh tempo auto-geser libur nasional 2026–2027, toggle Mode Utang Longgar 2 siklus, simulasi bunga bayar penuh vs minimum dalam integer murni).
  - Unit test baru di `test/features/wallet/` (`exchange_rate_service_test.dart`, `reconciliation_service_test.dart`, `credit_card_analytics_test.dart`).
- **Berikutnya:** Lanjut **Fase 4** (`4.1` transaksi berulang otomatis, `4.2` hubungkan notifikasi lokal H-1/hari-H, `4.3` Tabungan & Rem Belanja).

### 2026-12-06 — Firebase Auth + sinkron Firestore
- **Selesai:** Login/Daftar Email+Password (`SignInScreen`, redirect go_router, tombol Keluar). `FirestoreFinanceStore` membaca `users/{uid}/**` secara realtime dan menulis tiap mutasi sebagai satu WriteBatch (saldo via `FieldValue.increment`). Form Tambah Akun (bank/e-wallet/tunai/kartu kredit/utang) + empty state untuk user baru. Config Firebase via `--dart-define-from-file=firebase.env.json` (tidak di-commit) + skrip `tool/firebase_env_from_options.dart`. Tanpa config → Mode Demo.
- **Keputusan:** User memakai project `akarcode-studio` yang dipakai app lain → data AkarSaku di **named database `akarsaku`**; `firebase.json` hanya menarget database itu sehingga deploy rules tidak menimpa app lain.
- **Perbaikan:** Hero Hari Ini overflow saat user belum punya akun (baris defisit → Wrap + pesan ajakan tambah rekening); sheet Tambah Akun tampil di root navigator (sebelumnya tertutup nav kapsul).
- **Berikutnya:** Deploy rules ke database `akarsaku`, aktifkan MFA, uji di perangkat asli.

### 2026-12-06 — Parser BCA, BRI, Bank Jago + build iOS di CI
- **Selesai:** `BcaParser`, `BriParser`, `JagoParser` (multi-pocket) diverifikasi dengan e-statement asli user (saldo awal/akhir & saldo berjalan cocok sampai sen; PDF asli TIDAK di-commit). Nominal impor dihitung dalam sen; status staging baru `Lewati` untuk antar-kantong & nominal < Rp 1. Job CI build iOS (simulator, tanpa signing).
- **Keputusan:** Kantong non-IDR Jago diabaikan dulu. Deteksi bank pakai tanda tangan kuat (footer/header khas) sebelum kata kunci umum.
- **Berikutnya:** Firebase (proyek terpisah khusus AkarSaku disarankan), parser 5 bank sisa saat sampel ada.

### 2026-12-05/06 — Eksekusi Fase 0–2 (Claude)
- **Selesai:**
  - Proyek Flutter 3.50.2 / Dart 3.14.2 (`com.akarcode.akarsaku`), Riverpod 3, go_router, struktur `lib/` sesuai `GEMINI.md` §4.
  - Design tokens & tema *Clean Frosted Bento* (Alabaster/Obsidian, 4 preset ambien, Plus Jakarta Sans), widget inti `FrostedHeroCard`, `BentoCard`, `FloatingCapsuleNavBar`, `PrivacyAmountText`, UI states (skeleton/empty/error).
  - `privacyModeProvider` global + `NotificationCopy` (tanpa nominal saat privacy aktif), kunci biometrik `AppLockGate` + blur app switcher.
  - `firestore.rules` (isolasi uid, validasi int & enum, default deny) + uji emulator di `firestore-tests/`.
  - Catat Cepat (keypad `+ − 000`, auto-rekening, 5 kategori 1-tap, transfer berpasangan, haptic), Impor PDF (Syncfusion on-device) + Staging Review (validasi saldo, Merge/Pair/Baru, koreksi kategori, commit atomik).
  - `DailyAllowanceService`, `BestCardRecommender`, `NudgeService`, `InstallmentSimulator`, tabel libur nasional + cuti bersama 2026–2027 (SKB 3 Menteri) + auto-geser jatuh tempo.
  - Layar Hari Ini lengkap; Dompet, Komitmen, Bedah, Pengaturan versi awal.
  - CI GitHub Actions: format, analyze, test, build APK debug, uji rules.
- **Keputusan Teknis:**
  - Flutter 3.50 memisahkan Material ke paket `material_ui` → import `package:material_ui/material_ui.dart`.
  - Data sementara **in-memory + data demo** (`FinanceNotifier`) sampai proyek Firebase dibuat; antarmuka model sudah `toMap/fromMap` siap Firestore.
  - `ccMeta` diperluas: `rewardRatesBps`, `defaultRewardBps`, `rewardEarnedThisMonth`, `creditLimit`, `monthlyInterestBps` (dibutuhkan Kartu Terbaik & simulasi bunga). `accounts.bankCode` ditambahkan untuk impor.
  - Faktor cadangan r dihitung dalam basis point (`int`) → tanpa floating drift. Skor Kartu Terbaik: 60% reward + 40% hari bebas bunga.
  - Hari non-kerja bank = Sabtu/Minggu + libur nasional + cuti bersama (bisa dimatikan via `includeCutiBersama`).
- **Blocker:**
  - Proyek Firebase belum ada → perlu `flutterfire configure` (hasil `firebase_options.dart`/`google-services.json` sudah di-`.gitignore`), aktifkan Auth + MFA, deploy rules.
  - 7 parser bank "existing" dari FinApp tidak ada di repo; parser butuh sampel e-statement asli (disamarkan) per bank.
  - Syncfusion PDF butuh lisensi (gratis untuk Community License bila memenuhi syarat).
- **Langkah Sesi Berikutnya:**
  - Integrasi Firebase Auth + Firestore repository menggantikan data demo.
  - `1.3` parser 8 bank setelah sampel tersedia; lanjut Fase 3.

### 2026-12-06 — Inisialisasi Dokumentasi & Desain
- **Selesai:**
  - Penggabungan konsep *Jatah* + *FinApp* menjadi **AkarSaku** (*by Akarcode Studio*).
  - Prototipe UI interaktif *Clean Frosted Bento* disetujui.
  - Seluruh dokumen fondasi (`GEMINI.md`, `plan.md`, `SPEC.md`, `TASKS.md`, `DESIGN.md`, `SCHEMA.md`, `SECURITY.md`, `README.md`) selesai disusun.
- **Keputusan Teknis:**
  - Basis kode dikunci di **Flutter 3.50+ (Dart 3.14+)** agar parser PDF (Syncfusion) langsung berjalan di Android & iOS.
  - Nominal uang wajib disimpan sebagai `int` (Rupiah / satuan terkecil).
- **Langkah Sesi Berikutnya:**
  - Eksekusi `TASKS.md` mulai dari **0.1** hingga **0.5**.