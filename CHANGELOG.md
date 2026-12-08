# Changelog

Semua perubahan penting pada **AkarSaku** (*by Akarcode Studio*) dicatat di file ini.
Format mengacu pada [Keep a Changelog](https://keepachangelog.com/id/1.1.0/) dan [Semantic Versioning](https://semver.org/).

---

## [1.1.3] - 2026-12-08

### Ditambahkan
- **Smart Auto-Kategori Impor PDF + Auto-Learn:** `CategoryGuesser` diperluas mencakup seluruh 28 kategori merchant/mutasi bank Indonesia (biaya bank/BI-FAST, kopi, groceries, bensin/tol, pulsa/internet, langganan, kesehatan, hiburan, investasi, gaji/bonus/dividen/cashback) serta otomatis mengingat koreksi kategori user untuk impor PDF berikutnya.
- **Edit Kategori 1-Tap di Detail Mutasi:** Ketuk chip **Kategori** di detail mutasi untuk mengganti kategori (tersinkron langsung ke Firestore) dengan opsi *"Ingat pilihan ini untuk impor PDF berikutnya"*.

### Diperbaiki
- **Sejajarkan Detail Mutasi & Baris Transaksi:** Nilai pada sheet *Detail Mutasi* (`Tipe`, `Kategori`, `Rekening`, `Waktu`) kini rata kanan sejajar sempurna, dan kolom kanan `TransactionTile` memakai lebar minimum konsisten.

---

## [1.1.2] - 2026-12-08

### Ditambahkan
- **Ikon Aplikasi AkarSaku:** Ikon resmi Deep Emerald AkarSaku diterapkan ke seluruh ukuran launcher Android (`mipmap-mdpi` s/d `xxxhdpi`) dan iOS (`AppIcon.appiconset`).
- **Fitur Profil:** Kartu Profil lengkap di layar *Profil & Pengaturan* (avatar inisial, nama, email, statistik rekening/mutasi/target) + modal **Edit Profil** (nama tampilan, jenis penghasilan, tanggal gajian, mata uang) yang tersinkron ke Firestore & Firebase Auth.
- **Riwayat Mutasi (`/mutasi`) + Lazy Loading:** Halaman mutasi lengkap dengan pencarian, filter tipe (`Keluar`/`Masuk`/`Transfer`/`PDF`), filter rekening, ringkasan Masuk/Keluar, detail mutasi + hapus mutasi, serta paginasi *lazy loading* 25 item per batch.
- **Animasi Pembuka & Loading:** `AppSplashOverlay` (animasi pembuka emblem AkarSaku + tagline) dan `AkarLoadingIndicator` (animasi loading halus untuk *lazy loading*).

### Diperbaiki
- **Sejajarkan Badge PDF di Transaksi Terbaru:** Badge `PDF ✓` pada `TransactionTile` kini rata kanan di bawah nominal sehingga seluruh judul, badge, dan nominal sejajar rapi.

---

## [1.1.1] - 2026-12-08

### Ditambahkan
- **Geser Kiri Hapus Rekening:** Swipe ke kiri pada daftar *Semua Rekening* di tab Dompet menampilkan tombol sampah merah dengan dialog konfirmasi dan sinkronisasi hapus ke Firestore.
- **28 Kategori Lengkap:** Diperluas menjadi 21 kategori pengeluaran (Groceries, Bensin & Parkir, Pulsa & Internet, Kos & Rumah, Pendidikan, Keluarga, Perawatan Diri, Olahraga & Hobi, Liburan & Travel, Hadiah & Donasi, Hewan Peliharaan, dll.) dan 7 kategori pemasukan (Gaji, Bonus & THR, Freelance, Bisnis, Dividen & Bunga, Cashback & Refund, Pemasukan Lain) dengan tombol **Semua** di *Catat Cepat*.

### Diperbaiki
- **Light Mode Status Bar:** Ikon jam/baterai/sinyal di status bar Android/iOS kini otomatis gelap dan terbaca jelas di Light Mode (`AnnotatedRegion<SystemUiOverlayStyle>`).
- **Simulator Cicilan Baru:** Judul `Harga barang` dipindah ke atas input, input tanpa label mengambang, dan angka otomatis terformat pemisah ribuan saat mengetik (mis. `600,000`).
- **Ukuran Kartu Visual:** Lebar *Visual Card* kini responsif memenuhi lebar layar (dan mengintip kartu berikutnya bila ada lebih dari 1 rekening).

---

## [1.1.0] - 2026-12-08

### Ditambahkan
- **Dompet, Kurs & Kartu Kredit (Fase 3):**
  - Layanan kurs otomatis **Frankfurter API** dengan cache lokal 24 jam + opsi kurs manual override per mata uang dan konversi Net Worth multi-mata uang integer murni.
  - Kustomisasi *Visual Card* (tema warna, wallpaper pola `waves`/`grid`/`topo` atau foto lokal, nomor samaran, dan *expiry*).
  - Alur rekonsiliasi **Cocokkan Saldo** dengan pratinjau selisih real-time, transaksi penyesuaian otomatis, dan skor kelengkapan akun 100%.
  - **Smart Panel Kartu Kredit**: sisa cap reward bulanan, jatuh tempo auto-geser libur nasional Indonesia 2026–2027, toggle *Mode Utang Longgar* (2 siklus lunas penuh), dan simulasi bunga bayar penuh vs bayar minimum.
- **Komitmen, Budget & Tabungan (Fase 4):**
  - Transaksi berulang otomatis untuk tagihan/cicilan jatuh tempo + modal tambah Komitmen, Budget, dan Goal yang tersinkron ke Firestore.
  - Evaluasi Budget mingguan/bulanan/tahunan (penanda 80% & 100%) terhubung dengan notifikasi lokal H-1 & hari-H pukul 09:00 (mematuhi Privacy Mode).
  - **Tabungan & Rem Belanja**: *Runway* Dana Darurat, saran setor *Pay Yourself First*, kalkulator **Cek Sebelum Beli**, **Wishlist Masa Tunggu** (1/3/7 hari), dan **Tantangan Hemat 7 Hari**.
- **Bedah Pengeluaran, Laporan & Backup Terenkripsi (Fase 5):**
  - **Analitik**: filter bulan, bar rasio Kebutuhan/Keinginan/Tabungan, grafik Cashflow & tren Net Worth 6 bulan, dan *Heatmap* pengeluaran 30 hari.
  - **Bedah Bocor**: deteksi *Latte Factor*, kenaikan harga langganan, pola larut malam/mood impulsif, serta **Slider Skenario Pemangkasan** (0%–50%).
  - **Laporan & Data**: generator **Laporan PDF Bulanan** (Syncfusion PDF, mendukung Privacy Mode), ekspor **CSV** (RFC-4180), serta backup & restore lokal terenkripsi **`AES-256-GCM`** + `PBKDF2-HMAC-SHA256`.
- **Mulai dari Nol & Named Firestore Database:**
  - Data contoh (*demo seed*) dihapus dari produksi — aplikasi selalu mulai dari data nyata user dengan alur Onboarding profil dan impor PDF otomatis ke rekening.
  - Dukungan penuh *named database* Firestore **`akarsaku`** dalam project Firebase bersama (`akarcode-studio`), dengan CRUD atomik untuk seluruh koleksi (`accounts`, `transactions`, `commitments`, `budgets`, `goals`, `profile`).

### Diperbaiki
- Overflow layout di layar 360px untuk nominal miliaran pada Smart Panel Kartu Kredit, Simulator Cicilan, dan label sumbu grafik 6 bulan.
- Pembersihan `firebase.json` (hanya menarget database `akarsaku`) dan penghapusan cache `ios/SourcePackages` dari git.

---

## [1.0.0] - 2026-12-06

### Ditambahkan
- **Fondasi & Design System (Fase 0):** Identitas **AkarSaku** (`com.akarcode.akarsaku`), tema *Clean Frosted Bento* (Alabaster Light & Obsidian Dark, 4 preset latar ambien, Plus Jakarta Sans `tabular-nums`), `FrostedHeroCard`, `BentoCard`, `FloatingCapsuleNavBar`, `PrivacyAmountText`, `privacyModeProvider`, kunci biometrik `AppLockGate`, `firestore.rules` + 10 uji emulator, dan Firebase Auth Email/Password.
- **Unified Capture Engine (Fase 1):** Bottom sheet 2 tab (`Catat Cepat` < 3 detik dengan keypad `+ − 000` & haptic; `Impor PDF` dengan parser **BCA, BRI, Bank Jago multi-pocket**, validasi saldo, `DeduplicationService`, `TransferPairingService`, dan *Staging Review Screen*).
- **Layar Hari Ini (Fase 2):** `DailyAllowanceService` (*Jatah Harian* + cadangan 10–20% & defisit), `BestCardRecommender`, `NudgeService`, kartu *Tagihan Terdekat* 1-tap lunas, dan ringkasan Bento 2×2.
- **CI GitHub Actions:** format check, `flutter analyze`, `flutter test`, uji `firestore.rules`, serta build APK Android & iOS simulator.
