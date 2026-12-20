# Changelog

Semua perubahan penting pada **AkarSaku** (*by Akarcode Studio*) dicatat di file ini.
Format mengacu pada [Keep a Changelog](https://keepachangelog.com/id/1.1.0/) dan [Semantic Versioning](https://semver.org/).

---

## [1.8.0] - 2026-12-20

### Ditambahkan
- **Edit Tagihan & Reset Khusus Owner:** Tagihan/komitmen kini dapat diedit langsung dari halaman Komitmen, serta tombol *Reset Semua Data* hanya ditampilkan untuk akun owner.
- **SeaBankParser & Auto-Match Rekening PDF:** Dukungan impor e-statement **SeaBank** (terverifikasi 0 selisih saldo), input Nomor Rekening untuk auto-match impor PDF, dan pengelolaan **Kantong Bank Jago**.
- **Bedah Pengeluaran Real-Time & Auto-Learn:** Donut chart kategori, ranking pengeluaran, top 5 mutasi, grafik cashflow real-time, serta auto-kategori yang mempelajari koreksi pengguna.
- **Format Nominal Real-Time & Kategori Custom:** Pemisah ribuan Rupiah otomatis saat mengetik nominal di seluruh halaman, fitur tambah kategori custom, dan halaman penuh **Riwayat Mutasi** (beranda dibatasi top 10).

### Diperbaiki
- **Sinkronisasi Cloud & Beranda:** Menghubungkan *Cocokkan Saldo* nyata ke Firestore, persist & cloud-sync pengaturan tampilan, validasi format `EXP`, indikator **Online (hijau) / Offline (merah)**, sinkronisasi nama Google otomatis, serta mencegah Mode Defisit saat belum ada rekening.

---

## [1.6.0] - 2026-12-19

### Ditambahkan
- **Apple Wallet Vertical Stacked Card Deck & Grouped Multi-Pocket:** Tumpukan kartu vertikal saling mengintip (`64px` peek) dengan animasi GPU kurva iOS (`Cubic(0.32, 0.72, 0.0, 1.0)`, `420ms`), tombol `Selesai`, panel aksi cepat, serta pengelompokan otomatis sub-pocket bank digital (Bank Jago, SeaBank, Superbank, Jenius).
- **Review by Exception & Chunked WriteBatch (≤400 ops):** Layar *Staging Review* impor PDF kini memisahkan baris *Perlu Tinjauan* di atas dan melipat baris *Siap Simpan / Terverifikasi* ke akordeon di bawah; commit Firestore otomatis dipecah per 400 operasi.
- **Pencarian Global 1-Tap & Long-Press FAB `+`:** Ikon cari (`🔍`) persisten di header seluruh tab, tombol aksi Mode Defisit (*Tinjau Tagihan / Jeda Goal*) pada Hero Card, dan tekan lama FAB `+` untuk lompat langsung ke tab Impor PDF.
- **Halaman Changelog (`/changelog`) & About (`/tentang`):** Riwayat pembaruan kronologis dengan badge `Baru` / `Peningkatan` / `Perbaikan`, Komitmen Privasi On-Device, Lisensi Open-Source, kredit Akarcode Studio, dan **5-Tap Diagnostics Easter Egg** pada pil versi.

### Diperbarui
- **Design System v1.6.0 & Smart Contrast:** Obsidian Dark Tonal Elevation (`#080D0B` → `#111916` → `#1A2420`), Alabaster Light (`#F6F8F7`), Smart Contrast teks gelap `#07281E` pada tombol aksen `Mint` & `Amber`, dukungan `JetBrains Mono` (`AppTheme.mono`), serta ikon resmi **AkarSaku Logo Kit v2**.

---

## [1.3.0] - 2026-12-19

### Ditambahkan
- **100% Cloud Database Sync & Wajib Login:**
  - Aplikasi produksi kini selalu mewajibkan login & koneksi cloud Firestore (database khusus `akarsaku`, tanpa fallback mode lokal tanpa akun).
  - `AppDataSyncService`: sinkronisasi real-time lintas perangkat untuk **Patungan (Split Bill)**, **Wishlist & Tantangan 7 Hari**, **Fingerprint Riwayat Impor PDF**, dan **Aturan Kategori yang Dipelajari** di `users/{uid}/app_data/{docId}` beserta aturan keamanan `firestore.rules`.
  - Sinkronisasi pengaturan lintas perangkat (`SettingsSyncService`) & cadangan foto struk ke Firebase Storage.
- **Google Sign-In (Android & iOS):**
  - Login 1-tap dengan akun Google (`google_sign_in v7`), pendaftaran SHA-1/SHA-256 Android, dukungan `GIDClientID` + `REVERSED_CLIENT_ID` iOS, `signOutAll()` untuk sesi bersih, serta penanganan pesan error yang jelas.
- **Reset Semua Data (Mulai dari 0):** Menu aman dengan konfirmasi ketik `RESET` di halaman **Profil → Akun & Keamanan** untuk menghapus seluruh data cloud & lokal lalu kembali ke Onboarding awal.
- **5 Peningkatan UI/UX Flagship:**
  - **Shimmer Skeleton Bento** saat memuat snapshot cloud pertama (menghilangkan kilatan `Rp 0`).
  - **Animated Counter** (`easeOutCubic`, `tabularFigures`, patuh *Privacy Mode*) pada Hero **Jatah Harian** dan **Net Worth**.
  - **Transisi Tab Halus** (`180ms` fade + micro-slide) dan *active pill highlight* pada Floating Capsule Nav Bar.
  - **Pull-to-Refresh + Pill Status Sync Cloud** (*Menyinkronkan / Tersinkron / Offline*) di header seluruh tab.
  - **Empty State 2-CTA** langsung menyediakan tombol input manual maupun **Impor e-Statement PDF**.
- **Desain Ulang Splash Screen Deep Emerald:** Radial ambient glow, pulse ring halus, wordmark 2 warna (`AkarSaku`), tagline pill, progress bar gradien, dan signature *by Akarcode Studio*.
- **Auto-Capture Notifikasi Bank & Deep Link (`akarsaku://app/capture`):** Dukungan tangkap notifikasi transaksi bank Android & tempel notifikasi.
- **CI Cloud iOS Release IPA:** Workflow GitHub Actions otomatis menghasilkan artifact `akarsaku-ios-ipa` (`AkarSaku.ipa`) + skrip lokal `tool/prepare_ipa.sh`.

### Diperbaiki
- **Crash Launch iOS:** Menghapus placeholder `GoogleService-Info.plist` kosong dari IPA CI agar `FirebaseApp.configure()` tidak melempar `NSException` saat aplikasi dibuka.
- **Garis Bawah Kuning Splash Screen:** Membungkus `AppSplashOverlay` dengan `Material` agar seluruh teks mewarisi tipografi *Plus Jakarta Sans*.
- **Input Nomor Kartu & Alignment Expiry:** Membatasi kolom kartu di *Kustomisasi Kartu* tepat **4 digit terakhir** (`Last4CardDigitsFormatter`) dan meluruskan posisi kolom `Expiry` (`MM/YY`).
- **Terjemahan Bahasa Inggris Global:** Menambahkan 40+ string & pola dinamis yang sebelumnya masih berbahasa Indonesia di seluruh tab.

### Diperbarui & Dirapikan
- **Upgrade 45 Dependensi Flutter:** Termasuk `firebase_core 5.3.0`, `firebase_auth 7.2.0`, `cloud_firestore 7.3.0`, `firebase_storage 14.2.0`, `go_router 18.2.1`, `material_ui 1.14.0`, `file_picker 13.6.3`, `local_auth 3.0.4`, `flutter_local_notifications 23.2.0`, & `syncfusion_flutter_pdf 35.2.17`.
- **Struktur Proyek & Dokumentasi:** Menghapus dokumen perencanaan usang, memindahkan `DESIGN.md`, `SCHEMA.md`, `SECURITY.md` ke `docs/`, dan menambahkan `.vscode/settings.json` untuk meredam error ekstensi `gradle-server`.

---

## [1.2.0] - 2026-12-09

### Ditambahkan
- **3-Lapis Anti-Duplikat E-Statement & Chronological Anchor Balance:**
  - `StatementFingerprint`: mendeteksi & memperingatkan bila dokumen e-statement yang sama sudah pernah diimpor.
  - `DeduplicationService.findAlreadyImported` + `StagingStatus.alreadyImported` (*Sudah Ada*): baris PDF yang sudah pernah masuk otomatis dilewati (`included: false`) sehingga impor ulang/periode tumpang tindih tidak pernah menduplikasi transaksi atau saldo.
  - **Chronological Anchor Balance**: otomatis menjangkar saldo rekening ke *Saldo Akhir PDF* (+ transaksi manual setelah periode PDF) untuk statement terbaru, serta menjaga saldo tetap utuh (`historicalNoChange`) saat backfill e-statement bulan lampau.
  - Deteksi otomatis transfer ke/dari nama pemilik akun sendiri + dialog hapus rekening dengan pilihan *Rekening Saja* atau *Rekening & Mutasi*.
- **Halaman Profil Saya (`/profil`):** Kustomisasi foto avatar / 5 tema warna avatar, ringkasan 2×2 aktivitas akun, edit identitas finansial, reset password Firebase, dan pintasan 1-tap dari header aplikasi.
- **Kustomisasi Penuh (`/kustomisasi`):**
  - **Bahasa Aplikasi (`Bahasa Indonesia` / `English`)**.
  - **5 Warna Aksen (`Emerald`, `Sapphire`, `Violet`, `Amber`, `Rose`)** & kerapatan kartu (`Nyaman` / `Ringkas`).
  - **Tata Letak Home Bento** (sembunyikan/tampilkan tiap kartu di layar Hari Ini).
  - **Target Rasio Budget Custom** (`50/30/20`, `60/20/20`, `70/20/10`, `50/20/30`) yang dibandingkan langsung di tab *Analitik*.
  - **Kategori Custom User** (buat/hapus kategori sendiri lengkap dengan pilihan ikon & grup).
- **Bulk Edit Mutasi, Auto-Kategori Ulang 1-Tap & Undo:** Pilih banyak mutasi di *Riwayat Mutasi* untuk ganti kategori massal, tandai *Transfer Sendiri*, atau hapus dengan tombol **Urungkan (Undo)** + tombol *Auto-Kategori Ulang* untuk mutasi lama.
- **Smart Split Bill / Patungan & Piutang (`/patungan`):** Bagi rata tagihan bersama teman dengan presisi bilangan bulat, pantau total piutang belum dibayar, dan 1-tap **Lunas** yang otomatis mencatat pemasukan penggantian ke rekening.
- **Lampiran Foto Struk:** Lampirkan foto struk di *Catat Cepat* (dengan ekstraksi nominal cepat) maupun di *Detail Mutasi*.
- **Home Screen Widget Jatah Harian:** Widget layar utama Android native (`AkarSakuWidgetProvider`) & bridge iOS yang menampilkan *Jatah Harian* secara langsung dengan kepatuhan penuh pada *Privacy Mode* (`Rp ••••••`).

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
