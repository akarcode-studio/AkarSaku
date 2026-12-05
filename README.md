# AkarSaku

> **"Tahu. Atur. Tabung."** — Aplikasi keuangan pribadi *Clean Frosted Bento* oleh **Akarcode Studio**.

**AkarSaku** membantu menjawab tiga pertanyaan keuangan harian dalam hitungan detik: **boleh belanja berapa hari ini, pakai kartu yang mana, dan ke mana uang bocor**—dilengkapi pencatatan cepat (< 3 detik) serta impor e-statement PDF dari 8 bank Indonesia.

---

## Fitur Utama
- **Hari Ini (Home Bento):** Jatah Harian (*Safe-to-Spend* + cadangan 10–20%), rekomendasi Kartu Terbaik, tagihan terdekat, 1 *nudge* harian, dan *Privacy Mode* 1-tap.
- **Catat Cepat & Impor PDF:** Keypad kalkulator (< 3 detik) + parser e-statement **BCA, BRI, Mandiri, BNI, SeaBank, Superbank, Jenius, & Bank Jago (multi-pocket)** dengan validasi saldo dan anti-duplikat.
- **Dompet & Kartu:** Multi-mata uang (kurs otomatis Frankfurter API + manual), dek kartu visual (*drag-to-reorder*), rekonsiliasi saldo, dan panel pintar Kartu Kredit (auto-geser jatuh tempo libur nasional 2026–2027).
- **Komitmen & Perencana:** Timeline kewajiban 6 bulan, Simulator Cicilan Baru, Budget dengan alert 80%/100%, *Runway* Dana Darurat, *Pay Yourself First*, dan Tantangan Hemat 7 Hari.
- **Bedah Pengeluaran & Laporan:** Deteksi *Latte Factor* & kebocoran, Slider Pemangkasan, Heatmap 30 hari, serta ekspor **Laporan PDF Bulanan** & CSV.

---

## Tech Stack
- **Framework:** Flutter 3.50+ (Dart 3.14+)
- **State & Routing:** Riverpod 3 · `go_router`
- **Backend:** Firebase Auth (MFA) · Cloud Firestore
- **PDF & Grafik:** Syncfusion PDF · `printing` · `fl_chart`
- **Desain:** Clean Frosted Bento · `Plus Jakarta Sans` (`tabular-nums`)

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

### Mode Demo
Tanpa konfigurasi Firebase, app berjalan dengan **data contoh lokal** (in-memory) agar seluruh UI bisa dicoba.

### Menghubungkan Firebase
```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=<id-proyek-firebase>
```
File hasilnya (`lib/firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist`) **sudah di-`.gitignore`** — jangan di-commit ke repo publik.

### Uji Firestore Security Rules (emulator)
```bash
cd firestore-tests
npm ci
npm test   # butuh Java 21+
```

### Deploy Firestore Security Rules
```bash
npx firebase deploy --only firestore:rules
```

---

## Peta Dokumentasi Proyek
| File | Fungsi |
|---|---|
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