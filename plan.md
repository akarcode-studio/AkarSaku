# plan.md — Blueprint Pengembangan AkarSaku

Dokumen ini adalah panduan eksekusi bertahap untuk membangun **AkarSaku** (*by Akarcode Studio*) — aplikasi keuangan pribadi yang menggabungkan otak finansial proaktif (*Jatah*) dengan kecepatan operasional, 8 parser mutasi bank Indonesia, Privacy Mode, dan Laporan PDF (*FinApp*) dalam antarmuka **Clean Frosted Bento**.

---

## Ringkasan 5 Layar Utama
1. **Hari Ini (`today`):** Hero Frosted Card (*Jatah Harian* + cadangan 10–20%), *Kartu Terbaik*, *Tagihan Terdekat*, ringkasan Bento 2×2, maksimal 1 *Nudge*/hari, dan transaksi terbaru.
2. **Catat & Impor (`capture` — FAB `+`):** Bottom Sheet 2 tab:
   - *Tab A:* Input Cepat **< 3 detik** (keypad kalkulator, auto-rekening terakhir, 5 kategori 1-tap, haptic).
   - *Tab B:* **Impor E-Statement PDF/CSV** untuk **8 Bank Indonesia** (BCA, BRI, Mandiri, BNI, SeaBank, Superbank, Jenius, **Bank Jago multi-pocket**) + layar *Staging Review* (validasi saldo awal–akhir, anti-duplikat, *transfer pair*).
3. **Dompet & Kartu (`wallet`):** Net Worth multi-mata uang (kurs otomatis Frankfurter API + manual), dek kartu visual (*drag-to-reorder*, nomor samaran, wallpaper custom), skor kelengkapan catatan + rekonsiliasi saldo, serta *Smart Panel Kartu Kredit* (sisa cap reward, jatuh tempo auto-geser libur nasional 2026–2027, Mode Utang Longgar 2 siklus, simulasi bunga).
4. **Komitmen & Perencana (`commitments`):** 3 sub-tab (*Tagihan & Cicilan* + timeline 6 bulan + **Simulator Cicilan Baru**; *Budget* dengan alert 80%/100%; *Tabungan & Rem Belanja*: Runway Dana Darurat, *Pay Yourself First*, Wishlist masa tunggu, Tantangan Hemat 7 Hari).
5. **Bedah & Laporan (`insights`):** 3 sub-tab (*Analitik*: rasio Kebutuhan/Keinginan/Tabungan, Net Worth, Cashflow, Heatmap; *Bedah Bocor*: Latte Factor, langganan naik harga, pola larut malam/mood, terjemahan dampak & **Slider Pemangkasan**; *Laporan*: Preview/Share Laporan PDF bulanan & Ekspor CSV).

---

## Fase 0: Fondasi, Keamanan & Design System
**Target:** Basis proyek bersih (`com.akarcode.akarsaku`), aturan keamanan aktif, dan seluruh komponen UI *Clean Frosted Bento* siap pakai.
- Setup/rebranding aplikasi ke **AkarSaku** (`com.akarcode.akarsaku`) dan rapikan struktur `lib/features/`.
- Implementasi Design Tokens (`lib/core/theme/`): Light (Alabaster) & Dark (Obsidian), 4 preset latar ambien (`Minimal`, `Aurora`, `Midnight`, `Forest`), font `Plus Jakarta Sans`, dan helper `tabularFigures`.
- Bangun widget *reusable*: `FrostedHeroCard`, `BentoCard`, `FloatingCapsuleNavBar` (dengan center FAB `+`), dan `PrivacyAmountText`.
- Implementasi `privacyModeProvider` global (termasuk masking teks notifikasi).
- Audit & deploy `firestore.rules`, MFA Firebase, serta kunci biometrik perangkat.

## Fase 1: Unified Capture Engine (Input <3 Detik & 8 Parser Bank)
**Target:** Pencatatan manual super cepat dan impor mutasi PDF yang akurat tanpa duplikat.
- Bangun Modal Bottom Sheet 2-tab dari FAB (`+`).
- **Tab Catat Cepat:** Toggle Keluar/Masuk/Transfer, chip auto-rekening terakhir, 5 kategori tersering 1-tap, keypad kalkulator (`+`, `-`, `000`), dan haptic feedback.
- **Parser Bank Jago (Multi-Pocket):** Tambahkan ke 7 parser existing (BCA, BRI, Mandiri, BNI, SeaBank, Superbank, Jenius).
- **Staging Review Screen:** Validasi `Saldo Awal ✓` & `Saldo Akhir ✓`, *Deduplication Engine* (merge dengan catatan manual + badge `Terverifikasi PDF`), *Auto-Pair Transfer*, dan koreksi kategori 1-tap.

## Fase 2: Layar Hari Ini (Otak Finansial Proaktif)
**Target:** Menjawab *"boleh belanja berapa hari ini, pakai kartu apa, ada peringatan apa?"* dalam 3 detik.
- Bangun `DailyAllowanceService` (*Jatah Harian*) sesuai rumus di `SPEC.md`.
- Bangun `BestCardRecommender`: pilih kartu kredit terbaik berdasarkan reward, sisa cap bulanan, dan jatuh tempo terjauh.
- Rakit **Home Bento**: Hero *Jatah Harian*, 2 kartu sejajar (*Kartu Terbaik* & *Tagihan Terdekat* 1-tap lunas), grid ringkasan 2×2, maksimal 1 *Nudge*/hari, dan daftar transaksi terbaru.

## Fase 3: Dompet, Kartu Visual & Manajemen Kartu Kredit
**Target:** Kontrol penuh atas semua rekening, multi-mata uang, dan siklus kartu kredit.
- Header *Net Worth* dengan konversi kurs otomatis (Frankfurter API + cache 24 jam) dan opsi kurs manual.
- *Visual Card Deck* horizontal dengan *long-press drag-to-reorder*, nomor samaran, *expiry*, dan latar custom.
- Strip **Kesehatan Akun** (% kelengkapan catatan) + alur **Cocokkan Saldo** (rekonsiliasi).
- **Smart Panel Kartu Kredit**: sisa cap reward, tabel geser jatuh tempo libur nasional 2026–2027, indikator *Mode Utang Longgar* (2 siklus lunas penuh), dan simulasi bunga vs bayar minimum.

## Fase 4: Komitmen, Budget & Tabungan
**Target:** Mengunci kewajiban masa depan sekaligus mengerem belanja impulsif.
- **Tagihan & Cicilan:** Transaksi berulang otomatis, timeline kewajiban 6 bulan, dan **Simulator Cicilan Baru** (*real-time* dampak ke *Jatah Harian*).
- **Budget:** Progress bar per kategori (mingguan/bulanan/tahunan) dengan penanda 80% & 100% + notifikasi lokal H-1/hari-H jam 09:00.
- **Tabungan & Rem Belanja:** *Runway* Dana Darurat, *Pay Yourself First*, *Wishlist* masa tunggu, Cek Sebelum Beli, dan *Tantangan Hemat 7 Hari*.

## Fase 5: Bedah Pengeluaran, Laporan PDF & Polish
**Target:** Analitik mendalam, deteksi kebocoran uang, dan kesiapan rilis.
- **Analitik:** Filter bulan, bar rasio Kebutuhan/Keinginan/Tabungan, grafik *Net Worth* & *Cashflow*, serta *Heatmap* pengeluaran 30 hari.
- **Bedah Bocor:** Deteksi otomatis *Latte Factor*, kenaikan harga langganan, biaya tersembunyi, pola larut malam/mood, terjemahan dampak, dan **Slider Skenario Pemangkasan**.
- **Laporan & Data:** Generator **Laporan PDF Bulanan** multi-halaman (preview/share/print), ekspor CSV, dan backup lokal terenkripsi (`AES-256-GCM`).
- Uji performa 60/120Hz, verifikasi layout di lebar layar 360px, jalankan `flutter analyze` & seluruh *unit test*, lalu build release.