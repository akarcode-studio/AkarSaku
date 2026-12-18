# GEMINI.md — AkarSaku (by Akarcode Studio)

> **Instruksi untuk Agent (Antigravity):** Baca file ini sebelum membuat atau memodifikasi kode apa pun. Seluruh keputusan arsitektur, UI/UX, dan kualitas kode untuk **AkarSaku** wajib mengikuti standar di bawah ini.

---

## 1. Identitas Proyek & Stack Utama
- **Nama Aplikasi:** **AkarSaku** — *"Tahu. Atur. Tabung."*
- **Studio:** Akarcode Studio (`com.akarcode.akarsaku`)
- **Target Platform:** Android & iOS (Cross-platform, 1 codebase)
- **Basis Kode:** **Flutter 3.50+ (Dart 3.14+)** — fondasi *FinApp* (`flutter_money`) agar parser PDF lintas platform (Android & iOS) langsung berjalan, digabungkan dengan seluruh otak finansial proaktif dari *Jatah*.
- **State Management:** Riverpod 3 (`flutter_riverpod`)
- **Navigasi:** `go_router`
- **Backend & Auth:** Firebase Auth (dengan MFA bawaan) + Cloud Firestore + `firestore.rules` ketat
- **PDF Engine:** Syncfusion PDF (baca e-statement 8 bank + cetak laporan bulanan) & `printing`
- **Grafik:** `fl_chart`
- **Notifikasi:** `flutter_local_notifications` + `timezone`
- **Kurs Otomatis:** Frankfurter API (cache lokal 24 jam) + opsi kurs manual

---

## 2. Aturan Wajib (Non-Negotiable Rules)
1. **Integritas Angka Keuangan:**
   - Simpan nominal uang sebagai **`int`** (bilangan bulat dalam Rupiah / satuan terkecil mata uang) untuk menghindari *floating-point drift*.
   - **WAJIB** gunakan `FontFeature.tabularFigures()` pada seluruh widget teks yang menampilkan angka/nominal uang.
   - Nominal hingga miliaran (`Rp 9.999.999.999`) harus tetap muat rapi di lebar layar **360px** tanpa *overflow*.
2. **Privacy Mode Global:**
   - Semua nominal di UI **dan teks notifikasi lokal** wajib mematuhi state `privacyModeProvider`. Saat aktif, tampilkan `Rp ••••••`.
3. **Anti-Duplikat & Validasi Saldo Impor PDF:**
   - Setiap impor e-statement wajib melalui **Staging Review Screen** sebelum disimpan ke database.
   - Wajib validasi `saldoAwal` & `saldoAkhir`, deteksi duplikat terhadap catatan manual (±1 hari & nominal sama → tawarkan *merge* + badge `Terverifikasi PDF`), dan pasangkan (*pair*) transfer antar rekening sendiri.
4. **Keamanan & Privasi:**
   - Jangan pernah *hardcode* API key, kredensial, atau mencetak nominal/saldo user ke *console log* produksi.
   - Semua query Firestore wajib terisolasi per `request.auth.uid` dan tervalidasi oleh `firestore.rules`.
5. **Kualitas Kode & Testing:**
   - Setiap logika inti (kalkulasi *Jatah Harian*, *parser* bank, *deduplication*, *simulator cicilan*) wajib disertai *unit test* di folder `test/`.
   - Pastikan `flutter analyze` dan `flutter test` lulus tanpa error sebelum mencentang tugas di `TASKS.md`.

---

## 3. Design System: "Clean Frosted Bento"
Antarmuka **AkarSaku** harus terasa **clean, smooth, dan fluent** (selaras dengan DNA *Deep Emerald* Akarcode Studio) dengan hierarki permukaan yang ringan di 60/120Hz:

- **Aturan Frosted Glass (Blur Terbatas):**
  - Gunakan `BackdropFilter` (blur `20.0`) **HANYA** pada 3 elemen:
    1. **Hero Card** (Jatah Harian)
    2. **Floating Capsule Bottom Navigation Bar**
    3. **Modal Bottom Sheet** (Catat Cepat & Impor PDF)
  - Semua daftar transaksi, kartu bento ringkasan, dan analitik **WAJIB memakai kartu solid** dengan border tipis `1px` (`opacity 8%–12%`).
- **Palet Warna (Tokens):**
  - Light Canvas: `#F6F7F9` (Alabaster) | Light Card: `#FFFFFF`
  - Dark Canvas: `#0B0C0E` (Obsidian) | Dark Card: `#14161A`
  - Brand Primary (Akar Emerald): `#10B981` / Deep Emerald `#0B3C2D`
  - Semantic Amber (Peringatan 80% / Belum Cocok): `#F59E0B`
  - Semantic Rose (Overbudget / Kebocoran / Utang): `#F43F5E`
  - 4 Preset Latar Ambien Halus: `Minimal`, `Aurora`, `Midnight`, `Forest`.
- **Tipografi:**
  - Font utama: **Plus Jakarta Sans** (`google_fonts`).
- **Navigasi & Motion:**
  - **Floating Capsule Nav Bar** dengan 4 tab + 1 FAB (`+`) di tengah:
    `[ Hari Ini ]` — `[ Dompet ]` — **`( + )`** — `[ Komitmen ]` — `[ Bedah ]`
  - Kurva animasi standar: `Curves.easeOutCubic` / *spring physics* halus + `HapticFeedback.lightImpact()` pada keypad angka dan tombol simpan.

---

## 4. Konvensi Struktur Folder (`lib/`)
```text
lib/
├── core/
│   ├── constants/        # Warna, tokens, tabel libur nasional 2026-2027
│   ├── theme/            # Clean Frosted Bento theme & ambient backdrops
│   └── utils/            # Currency formatter (tabular), date helpers
├── features/
│   ├── today/            # Layar 1: Jatah Harian, Kartu Terbaik, Nudge, Home Bento
│   ├── capture/          # Layar 2 (FAB): Input Cepat <3 dtk + Staging Impor PDF (8 Bank)
│   ├── wallet/           # Layar 3: Rekening, Kartu Visual, CC Smart Panel, Rekonsiliasi
│   ├── commitments/      # Layar 4: Tagihan, Timeline 6 bln, Simulator Cicilan, Budget, Goal
│   ├── insights/         # Layar 5: Analitik, Heatmap, Bedah Kebocoran, Laporan PDF & CSV
│   └── settings/         # Profil, Biometrik, Privacy Mode, Backup AES-256-GCM, Bahasa ID/EN
├── router/               # Konfigurasi go_router
└── shared/               # Providers global (privacy, currency), widgets (FrostedCard, BentoCard)
```

---

## 5. Cara Kerja Agent per Sesi
1. Rujuk standar teknis di `docs/SCHEMA.md`, `docs/SECURITY.md`, dan `docs/DESIGN.md` sebelum memodifikasi arsitektur atau UI.
2. Sebelum menulis kode besar, tampilkan daftar file yang akan dibuat/dimodifikasi.
3. Kerjakan satu sub-tugas hingga tuntas, lalu jalankan `flutter analyze` & `flutter test` sebelum commit.