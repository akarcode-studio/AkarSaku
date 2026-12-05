# TASKS.md — Tracker Eksekusi AkarSaku

> **Panduan untuk Agent:** Kerjakan tugas secara berurutan dari atas ke bawah. Centang `[x]` hanya setelah kode selesai, `flutter analyze` bersih, dan unit test terkait lulus.

---

## Fase 0: Fondasi, Keamanan & Design System
- [x] **0.1** Setup/rebranding identitas app ke **AkarSaku** (`com.akarcode.akarsaku`) dan rapikan struktur `lib/features/`.
- [x] **0.2** Buat `lib/core/theme/app_tokens.dart` & `app_theme.dart` (Alabaster Light, Obsidian Dark, Emerald/Amber/Rose, 4 preset backdrop, Plus Jakarta Sans).
- [x] **0.3** Buat widget inti: `FrostedHeroCard`, `BentoCard`, `FloatingCapsuleNavBar` (4 tab + center FAB), dan `PrivacyAmountText` (wajib `tabularFigures`).
- [x] **0.4** Implementasi `privacyModeProvider` global (UI + masking notifikasi).
- [ ] **0.5** Audit & deploy `firestore.rules`, pastikan MFA Firebase aktif, dan tambahkan kunci biometrik lokal.
  - ✅ `firestore.rules` + 10 uji emulator lulus · ✅ kunci biometrik (`AppLockGate`) · ✅ Auth Email/Password + sinkron Firestore (named database `akarsaku`) · ⏳ deploy rules & aktivasi MFA di Firebase Console (oleh user).

## Fase 1: Unified Capture Engine (Input <3 Detik & 8 Parser Bank)
- [x] **1.1** Buat Modal Bottom Sheet 2-tab (`Catat Cepat` & `Impor PDF`) yang dipicu dari center FAB (`+`).
- [x] **1.2** Implementasi **Tab Catat Cepat**: toggle tipe, auto-rekening terakhir, 5 kategori 1-tap, keypad kalkulator (`+`, `-`, `000`), dan haptic feedback.
- [ ] **1.3** Tambahkan **Parser Bank Jago (Multi-Pocket)** ke koleksi 7 parser bank existing.
  - 🟡 BCA, BRI, Bank Jago (multi-pocket) selesai & diverifikasi dengan e-statement asli (saldo cocok sampai sen). Sisa: Mandiri, BNI, SeaBank, Superbank, Jenius (butuh sampel).
- [x] **1.4** Bangun `DeduplicationService` (deteksi duplikat ±1 hari + nominal sama) & `TransferPairingService`.
- [x] **1.5** Bangun **Staging Review Screen** (banner validasi saldo awal–akhir, badge status Baru/Merge/Pair, koreksi kategori 1-tap, commit batch).
- [x] **1.6** Tulis *unit test* untuk parser Bank Jago, deduplikasi, dan pairing transfer.
  - ✅ Deduplikasi, pairing, validasi saldo, staging, parser BCA/BRI/Jago (fixture fiktif di `test/fixtures/statements/`).

## Fase 2: Layar Hari Ini (Home Bento)
- [x] **2.1** Implementasi `DailyAllowanceService` (*Jatah Harian* + cadangan 10–20% + *edge case* defisit).
- [x] **2.2** Implementasi `BestCardRecommender` (reward, sisa cap, jatuh tempo terjauh).
- [x] **2.3** Rakit layar **Hari Ini**: Hero *Jatah Harian*, 2 kartu sejajar (*Kartu Terbaik* & *Tagihan Terdekat* 1-tap lunas), grid Bento 2×2, 1 *Nudge*/hari, dan list transaksi terbaru.
- [x] **2.4** Tulis *unit test* untuk `DailyAllowanceService` & `BestCardRecommender`.

## Fase 3: Dompet, Kartu Visual & Manajemen Kartu Kredit
- [ ] **3.1** Bangun header *Net Worth* + layanan kurs otomatis (Frankfurter API cache 24 jam) & opsi kurs manual.
  - 🟡 Sebagian: header Net Worth (IDR). Layanan kurs belum.
- [ ] **3.2** Bangun *Visual Card Deck* horizontal (nomor samaran, expiry, tema kartu, *drag-to-reorder*).
  - 🟡 Sebagian: dek kartu + drag-to-reorder + nomor samaran/expiry/tema. Wallpaper custom belum.
- [ ] **3.3** Bangun strip **Kesehatan Akun** (% kelengkapan catatan) + modal **Cocokkan Saldo**.
  - 🟡 Sebagian: strip Kesehatan Akun. Modal Cocokkan Saldo belum.
- [ ] **3.4** Bangun **Smart Panel Kartu Kredit**: sisa cap reward, tabel libur nasional 2026–2027 (auto-geser jatuh tempo), *Mode Utang Longgar*, dan simulasi bunga.
  - 🟡 Sebagian: tabel libur 2026–2027 + auto-geser (teruji). Panel UI belum.

## Fase 4: Komitmen, Budget & Tabungan
- [ ] **4.1** Bangun Sub-tab **Tagihan & Cicilan**: timeline kewajiban 6 bulan, transaksi berulang otomatis, dan **Simulator Cicilan Baru**.
  - 🟡 Sebagian: timeline 6 bulan + Simulator Cicilan (teruji). Transaksi berulang otomatis belum.
- [ ] **4.2** Bangun Sub-tab **Budget**: progress bar per kategori (garis penanda 80% & 100%) + jadwal notifikasi lokal H-1/hari-H jam 09:00.
  - 🟡 Sebagian: progress bar + penanda 80/100%, `NotificationService` (H-1/hari-H 09:00, masking privacy). Belum dihubungkan ke data.
- [ ] **4.3** Bangun Sub-tab **Tabungan & Rem Belanja**: *Runway* Dana Darurat, *Pay Yourself First*, *Wishlist* masa tunggu, Cek Sebelum Beli, dan *Tantangan Hemat 7 Hari*.

## Fase 5: Bedah Pengeluaran, Laporan PDF & Polish
- [ ] **5.1** Bangun Sub-tab **Analitik**: filter bulan, bar rasio Kebutuhan/Keinginan/Tabungan, grafik *Net Worth* & *Cashflow*, dan *Heatmap* 30 hari.
- [ ] **5.2** Bangun Sub-tab **Bedah Bocor**: deteksi *Latte Factor*, kenaikan langganan, pola larut malam/mood, terjemahan dampak, dan **Slider Skenario Pemangkasan**.
- [ ] **5.3** Bangun Sub-tab **Laporan & Data**: Laporan PDF Bulanan (preview/share/print), ekspor CSV, dan backup terenkripsi `AES-256-GCM`.
- [ ] **5.4** Verifikasi akhir: uji lebar layar 360px, performa 60/120Hz, `flutter analyze`, semua `flutter test` hijau, dan build APK/IPA release.