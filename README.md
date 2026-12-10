# AkarSaku `v1.2.0`

> **"Tahu. Atur. Tabung."** — Aplikasi keuangan pribadi *Clean Frosted Bento* oleh **Akarcode Studio**.

**AkarSaku** membantu menjawab tiga pertanyaan keuangan harian dalam hitungan detik: **boleh belanja berapa hari ini, pakai kartu yang mana, dan ke mana uang bocor**—dilengkapi pencatatan cepat (< 3 detik), impor e-statement PDF bank Indonesia, dan backup terenkripsi `AES-256-GCM`.

---

## Fitur Utama
- **Hari Ini (Home Bento):** Jatah Harian (*Safe-to-Spend* + cadangan 10–20%), rekomendasi Kartu Terbaik, tagihan terdekat 1-tap lunas, 1 *nudge* harian, dan *Privacy Mode* 1-tap.
- **Catat Cepat & Impor PDF:** Keypad kalkulator (< 3 detik) + parser e-statement (**BCA, BRI, Bank Jago multi-pocket** siap pakai; Mandiri, BNI, SeaBank, Superbank, Jenius menyusul) dengan validasi saldo, anti-duplikat, auto-pair transfer, dan dukungan PDF berpassword.
- **Dompet & Kartu:** Multi-mata uang (kurs otomatis Frankfurter API cache 24 jam + override manual), dek kartu visual (*drag-to-reorder*, tema warna & wallpaper pola/foto), rekonsiliasi **Cocokkan Saldo**, dan **Smart Panel Kartu Kredit** (sisa cap reward, auto-geser jatuh tempo libur nasional 2026–2027, Mode Utang Longgar, simulasi bunga).
- **Komitmen & Perencana:** Timeline kewajiban 6 bulan, transaksi berulang otomatis, Simulator Cicilan Baru, Budget mingguan/bulanan/tahunan (penanda 80%/100% + notifikasi lokal H-1/hari-H jam 09:00), *Runway* Dana Darurat, *Pay Yourself First*, Cek Sebelum Beli, *Wishlist* masa tunggu, dan Tantangan Hemat 7 Hari.
- **Bedah Pengeluaran & Laporan:** Filter bulan, rasio Kebutuhan/Keinginan/Tabungan, grafik Cashflow & Net Worth 6 bulan, *Heatmap* 30 hari, deteksi *Latte Factor* / kenaikan langganan / pola larut malam + Slider Pemangkasan, ekspor **Laporan PDF Bulanan** & CSV, serta backup terenkripsi **`AES-256-GCM`**.

---

## Pintasan & Auto-capture
- **Catat Cepat 1-tap:** deep link `akarsaku://app/capture`. iOS: app Pintasan (Shortcuts) → aksi *Open URL* → tetapkan ke Action Button / Back Tap. Android: tambahkan sebagai pintasan URL di launcher atau Tasker.
- **Auto-capture notifikasi bank (Android):** Pengaturan → *Auto-capture notifikasi bank* → izinkan akses notifikasi. Notifikasi BCA, BRImo, dan Jago muncul di Hari Ini untuk dicatat 1 tap.
- **Tempel notifikasi bank (semua platform):** salin teks notifikasi, lalu Pengaturan → *Tempel notifikasi bank*. Satu-satunya jalur di iOS.

## Tech Stack
- **Framework:** Flutter 3.50+ (Dart 3.14+)
- **State & Routing:** Riverpod 3 · `go_router`
- **Backend:** Firebase Auth · Cloud Firestore (*named database* `akarsaku`)
- **PDF & Enkripsi:** Syncfusion PDF · `cryptography` (`AES-256-GCM` + `PBKDF2-HMAC-SHA256`)
- **Desain:** Clean Frosted Bento · `Plus Jakarta Sans` (`tabular-nums`) · Custom 60/120Hz charts

---

## Setup Lokal

### Prasyarat
- Flutter SDK `>= 3.50.0`
- Dart SDK `>= 3.14.0`
- Firebase CLI & Node.js (untuk uji `firestore.rules`)

### Menjalankan Aplikasi
```bash
# 1. Install dependensi
flutter pub get

# 2. Jalankan analisis statis & unit test
flutter analyze
flutter test

# 3. Jalankan aplikasi di emulator / perangkat
flutter run
```

### Mulai dari Nol
App **tidak memakai data contoh**. Alur user baru: Daftar → isi profil (nama, jenis penghasilan,
tanggal gajian) → Hari Ini menampilkan panduan *Mulai pakai AkarSaku* → Impor e-statement PDF
(rekening dibuat otomatis dari bank & saldo awal di PDF; PDF berpassword didukung) atau tambah
rekening manual. Tanpa konfigurasi Firebase app jalan di **mode lokal** (kosong, tidak tersimpan).

### Menghubungkan Firebase
1. Aktifkan **Authentication → Email/Password** di Firebase Console.
2. Buat database Firestore bernama **`akarsaku`** (Firestore → *Create database* → Database ID `akarsaku`).
   Data AkarSaku disimpan di *named database* ini supaya tidak bercampur dengan app lain
   di project Firebase yang sama, dan rules-nya bisa di-deploy tanpa menimpa rules app lain.
3. Generate config lalu ubah jadi file env lokal:
```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=<id-proyek-firebase>
dart run tool/firebase_env_from_options.dart   # → firebase.env.json
flutter run --dart-define-from-file=firebase.env.json
```
Alternatif: cukup `flutter run` bila `google-services.json` / `GoogleService-Info.plist` hasil
`flutterfire configure` ada di laptopmu (app memakai config native tersebut).
`lib/firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist` dan `firebase.env.json`
**sudah di-`.gitignore`** — jangan di-commit ke repo publik. Format env: `firebase.env.example.json`.

### Build Release
```bash
# Android APK release
flutter build apk --release --dart-define-from-file=firebase.env.json

# iOS release (butuh Xcode & signing)
flutter build ios --release --dart-define-from-file=firebase.env.json
```

### Uji Firestore Security Rules (emulator)
```bash
cd firestore-tests
npm ci
npm test   # butuh Java 21+
```

### Deploy Firestore Security Rules
`firebase.json` hanya menarget database `akarsaku`, jadi rules database `(default)` milik app lain tidak tersentuh:
```bash
npx firebase deploy --only firestore:akarsaku --project <id-proyek-firebase>
```

---

## Peta Dokumentasi Proyek
| File | Fungsi |
|---|---|
| `CHANGELOG.md` | Riwayat rilis & perubahan versi aplikasi |
| `GEMINI.md` | Aturan kerja AI agent, standar kode, & ringkasan Design Tokens |
| `plan.md` | Roadmap pengembangan Fase 0 sampai Fase 5 |
| `SPEC.md` | Rumus finansial, alur deduplikasi PDF, & aturan bisnis |
| `TASKS.md` | Checklist tugas atomik per fase |
| `PROGRESS.md` | Log progres lintas sesi |
| `DESIGN.md` | Panduan visual *Clean Frosted Bento* |
| `SCHEMA.md` | Struktur koleksi Firestore & pipeline data |
| `SECURITY.md` | Kebijakan keamanan, Privacy Mode, & enkripsi |

---

Dibangun oleh **Akarcode Studio** (`com.akarcode.akarsaku`).