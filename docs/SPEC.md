# SPEC.md — Spesifikasi Teknis & Aturan Bisnis AkarSaku (v1.6.0)

Dokumen ini menjadi *single source of truth* untuk rumus finansial, *edge cases*, skema data Firestore, pipeline impor e-statement PDF, dan seluruh fitur fungsional **AkarSaku** (*by Akarcode Studio*).

---

## 1. Rumus Finansial Inti & Edge Cases

### 1.1 Jatah Harian (*Daily Safe-to-Spend*)
Menghitung nominal aman yang boleh dibelanjakan hari ini tanpa mengganggu tabungan goal, tagihan kartu kredit, maupun komitmen hingga gajian berikutnya:

$$
\text{Saldo Bebas} = \text{Saldo Likuid} - \text{Alokasi Goal} - \text{Tagihan CC Berjalan} - \text{Tagihan \& Cicilan s/d Gajian}
$$

$$
\text{Jatah Harian} = \left\lfloor \frac{\max(0,\ \text{Saldo Bebas})}{\max(1,\ \text{Sisa Hari s/d Gajian})} \times (1 - r) \right\rfloor
$$

- **Faktor Cadangan ($r$) berdasarkan Tipe Penghasilan:**
  - Penghasilan Tetap: $r = 0.10$ (10%)
  - Penghasilan Campuran: $r = 0.15$ (15%)
  - Penghasilan Tidak Tentu: $r = 0.20$ (20%)
- **Edge Case 1 — Mode Defisit ($\text{Saldo Bebas} \le 0$):**
  - **Dilarang** menampilkan angka minus (seperti `-Rp 45.000 / hari`).
  - Tampilkan `Rp 0 / hari` dengan status semantik terkunci **Rose (`#F43F5E`)** (*"Mode Defisit"*), tampilkan nominal selisih defisit di subteks (*"Defisit Rp X menuju gajian — hindari pengeluaran non-esensial"*), dan tombol CTA *"Tinjau Tagihan / Jeda Goal"*.
- **Edge Case 2 — Auto-Clamp Tanggal Gajian 31:**
  - Jika pengguna memilih tanggal gajian `31` (atau `29/30`), sistem wajib melakukan *clamp* otomatis ke hari terakhir bulan berjalan (`28/29` Februari, `30` April/Juni/September/November).
  - Sediakan opsi geser otomatis ke hari kerja terakhir bila tanggal gajian jatuh di akhir pekan.

### 1.2 Anti *Double-Counting* Kartu Kredit
- Belanja menggunakan Kartu Kredit dicatat sebagai `expense` (mengurangi *Jatah Harian* dan masuk analitik pengeluaran).
- Pembayaran tagihan Kartu Kredit dari rekening bank **wajib** bertipe **`transfer_cc`** (*Transfer / Pembayaran CC*) agar tidak dihitung ganda sebagai pengeluaran maupun mengurangi *Jatah Harian* dua kali.

### 1.3 Penyimpanan Uang: Minor Unit (`int`)
- Seluruh nominal uang **wajib disimpan sebagai `int` dalam *minor unit*** untuk menghindari *floating-point drift* pada multi-mata uang:
  - `IDR` (`decimalDigits: 0`): `Rp 10.500` disimpan sebagai `10500`.
  - `USD` / `SGD` / `EUR` (`decimalDigits: 2`): `$10.50` disimpan sebagai `1050`.

### 1.4 Simulator Cicilan Baru
Saat pengguna memasukkan harga barang ($P$) dan tenor bulan ($n \in \{3, 6, 12, 24\}$):

$$
\text{Cicilan Bulanan} = \left\lceil \frac{P}{n} \right\rceil, \qquad \text{Dampak Jatah Harian} = \left\lceil \frac{\text{Cicilan Bulanan}}{30} \right\rceil
$$

### 1.5 Rekomendasi Kartu Terbaik & Geser Jatuh Tempo Libur
- **Best Card Recommender:** Mengurutkan kartu kredit berdasarkan (1) *Reward Rate* kategori aktif, (2) sisa *cap* bulanan (skor 0 jika cap penuh), dan (3) jarak jatuh tempo terjauh.
- **Geser Libur Nasional (2026–2027):** Jika jatuh tempo kartu kredit jatuh pada Sabtu, Minggu, atau hari libur nasional Indonesia (`lib/core/constants/holidays.dart`), tanggal otomatis digeser ke hari kerja berikutnya dengan indikator `(Auto-Geser)`.

---

## 2. Pipeline Impor E-Statement PDF (On-Device)

### 2.1 Bank yang Didukung (8 Bank Indonesia)
`BCA`, `BRI`, `Mandiri`, `BNI`, `SeaBank`, `Superbank`, `Jenius`, dan `Bank Jago` (termasuk identifikasi *Multi-Pocket*).

### 2.2 Entry Points
1. **OS Share Sheet (Prioritas UX):** Daftarkan AkarSaku sebagai target *Share* (Android Intent / iOS Share Extension) agar PDF dari m-Banking atau WhatsApp langsung masuk ke alur impor.
2. **FAB (`+`) → Tab Impor PDF** (atau *Long-Press* pada FAB `+` untuk lompat langsung ke Impor PDF).

### 2.3 Alur Pemrosesan (*Staging Review by Exception*)
1. **Dialog Password PDF (On-Device):** Jika file PDF terkunci (umumnya format `DDMMYYYY`), tampilkan dialog input password sebelum *parsing*. Password **tidak pernah disimpan** ke database, disk, maupun log. Seluruh ekstraksi berjalan **100% di perangkat**.
2. **Detect Bank & Chronological Balance Anchor:** Identifikasi bank otomatis dan validasi $\text{Saldo Awal} + \sum \text{Kredit} - \sum \text{Debit} = \text{Saldo Akhir}$. Untuk impor mundur (*backfill*), urutkan ulang *anchor saldo* dari titik kronologis paling awal.
3. **3 Lapis Anti-Duplikat & Auto-Pair:**
   - Cocokkan dengan catatan manual pada akun yang sama (`abs(txPdf.date - txManual.date) <= 1 hari` DAN `txPdf.amount == txManual.amount`) → status `Merge` (pertahankan catatan manual + flag `isVerifiedByPdf: true`).
   - Deteksi transfer antar rekening sendiri (`-X` di Akun A & `+X` di Akun B dalam ±1 hari) dan pembayaran CC → status `Transfer Pair` / `Transfer CC`.
4. **Kamus Auto-Kategori Ringan:** Simpan pembelajaran koreksi kategori user (`normalizedMerchant -> categoryId`) dalam **1 dokumen map kecil** per user di Firestore agar hemat *reads* dan berjalan instan (<50ms).
5. **Review by Exception:**
   - **Perlu Tinjauan (Atas):** Hanya tampilkan item *Uncategorized*, *Potensi Duplikat*, atau anomali.
   - **Siap Simpan / Terverifikasi (Bawah):** Masuk dalam akordeon *collapsible* agar pengguna tidak lelah menyisir 60–100 baris.
6. **Bulk Commit Atomik:** Simpan hasil konfirmasi menggunakan Firestore `WriteBatch` (dipecah per maksimal 400 operasi).

---

## 3. Fitur Harian, Profil & Info Ekosistem

### 3.1 Pencarian & Filter Global Transaksi
- Akses 1-tap dari ikon kaca pembesar di header persisten atau tautan *"Lihat semua / Cari"* di daftar mutasi.
- Mendukung pencarian teks (*merchant*, catatan, kategori) + *filter chips* cepat (`Semua`, per Bank, `Terverifikasi`, `Transfer`).

### 3.2 Onboarding 30 Detik (3 Langkah)
Saat login pertama kali (atau akun baru):
1. **Tanggal Gajian** (slider 1–31 dengan info *auto-clamp*).
2. **Tipe Penghasilan** (`Tetap 10%`, `Campuran 15%`, `Tidak Tentu 20%`).
3. **Saldo Likuid Awal** + opsi 1-tap **"Coba Data Contoh"** agar pengguna langsung melihat *Jatah Harian* tanpa input dari nol.

### 3.3 Profil Pengguna, Personalisasi, Changelog & About
- **Edit Profil & Foto:** Ubah nama tampilan, tanggal gajian, tipe penghasilan (langsung menghitung ulang cadangan *Jatah Harian*), unggah foto profil asli, atau pilih 6 avatar preset.
- **Changelog (Riwayat Pembaruan):** Daftar kronologis versi dengan badge non-teknis (`Baru`, `Peningkatan`, `Perbaikan`) + *bottom sheet* otomatis 1× saat versi baru terpasang.
- **About (Tentang AkarSaku):**
  - Logo AkarSaku, versi & build (`v1.6.0 (build 32)`).
  - **5-Tap Diagnostics Easter Egg:** Ketuk pil versi 5 kali untuk membuka *Diagnostics Sheet* (status sync Firestore, cache kurs Frankfurter, mode minor unit, dan daftar versi 8 parser bank).
  - Kredit **Akarcode Studio** (`akarcodestudio.vercel.app`) & `f-root.is-a.dev`, tombol **Request Bank / Kirim Sampel PDF**, Komitmen Privasi On-Device, Kebijakan Privasi, dan Lisensi Open-Source.

---

## 4. Prioritas Rilis (Anti *Feature Bloat*)
- **v1.0 (Wajib Tajam):** Jatah Harian (+ *Mode Defisit* & *Auto-Clamp*), Catat Cepat `<3 detik`, Impor PDF (*Password Prompt* + *Review by Exception* + fokus 3–4 bank sampel asli dulu), Dompet (*Apple Wallet Stack* + *Grouped Multi-Pocket* + Rekonsiliasi), Tagihan & Budget, Privacy Mode, Global Search, Onboarding 30 Detik, Profil/Settings/Changelog/About.
- **v1.1 (Tahap Lanjutan):** Kartu Terbaik + Simulasi CC, Simulator Cicilan, Bedah Kebocoran (*Latte Factor* & langganan), Laporan PDF bulanan, *Split Transaction / Reimburse*.
- **v1.2 (Pasca-Rilis / Pro):** Wishlist masa tunggu, Tantangan Hemat 7 Hari, *Mood tagging*, Mode Utang Longgar, dan AI Narasi.

---

## 5. Keamanan & Privasi
- **Isolasi Firestore:** Seluruh akses `users/{uid}/**` wajib lolos `firestore.rules` dengan uji otomatis Firebase Emulator.
- **Keamanan Login:** Kunci biometrik perangkat (`local_auth`) + **Firebase Native MFA** (bukan TOTP lokal pasca-login).
- **Privacy Mode Global:** Masking `Rp ••••••` di seluruh UI, teks notifikasi lokal, dan Home Screen Widget.
- **Backup Terenkripsi:** Ekspor cadangan lokal dengan `AES-256-GCM`.