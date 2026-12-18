# DESIGN.md — Sistem Desain "Clean Frosted Bento" (AkarSaku v1.6.0)

Panduan visual, *design tokens*, arsitektur animasi 60/120fps, dan tata letak komponen untuk **AkarSaku** (*by Akarcode Studio*).

---

## 1. Filosofi Visual & Aturan Frosted Glass
- **Clean, Smooth & Fluent:** Permukaan bersih, kontras angka tajam, dan ruang bernapas lega agar keputusan keuangan terbaca dalam < 3 detik.
- **Restricted Frosted Glass (`BackdropFilter` blur `20.0`):** Efek kaca **dibatasi HANYA pada 3 elemen statis/overlay** agar performa tetap 60/120Hz:
  1. `FrostedHeroCard` (Jatah Harian — berubah ke tint *Rose* saat *Mode Defisit*)
  2. `FloatingCapsuleNavBar` (Navigasi bawah)
  3. `ModalBottomSheet` (Catat Cepat / Impor PDF, Edit Profil, Diagnostics)
- **Solid `BentoCard` & Tonal Elevation:**
  - Semua kartu lain (mutasi, ringkasan, budget, analitik, profil) wajib memakai permukaan **solid** tanpa blur.
  - **Alabaster Light:** Border crisp `1px` (`#E2E8F0`) + bayangan sangat halus.
  - **Obsidian Dark:** Andalkan **Tonal Elevation** (`#080D0B` kanvas → `#111916` kartu → `#1A2420` nested) dengan border putih super tipis (`opacity 6%`) agar tidak terkesan berkotak-kotak.

---

## 2. Color Tokens & Smart Contrast

### Kanvas & Permukaan
| Token | Alabaster (Light) | Obsidian (Dark) | Penggunaan |
|---|---|---|---|
| `bgCanvas` | `#F6F8F7` | `#080D0B` | Latar utama layar |
| `bgCard` | `#FFFFFF` | `#111916` | Solid `BentoCard` |
| `borderSubtle` | `#E2E8F0` | `rgba(255, 255, 255, 0.06)` | Garis tepi kartu |
| `textPrimary` | `#0F172A` | `#F8FAFC` | Heading & nominal utama |
| `textMuted` | `#64748B` | `#94A3B8` | Label, subteks, tanggal |

### Warna Semantik Keuangan (TERKUNCI PERMANEN)
Warna berikut **tidak boleh berubah** meskipun pengguna mengganti warna aksen tema:
- **Aman / Positif / Terverifikasi:** `#10B981` (Emerald)
- **Waspada / Budget ≥80% / Nudge / Duplikat:** `#F59E0B` (Amber)
- **Bahaya / Overbudget ≥100% / Defisit / Utang:** `#F43F5E` (Rose)

### 5 Warna Aksen Personalisasi (Hanya Elemen Interaktif)
Dipakai untuk pill nav aktif, tombol `+`, CTA utama, dan glider segmented control:
1. `Emerald` (`#10B981`) — teks tombol `#FFFFFF`
2. `Mint` (`#20D4BF`) — **Smart Contrast:** wajib teks gelap `#07281E` di atas tombol solid
3. `Ocean` (`#0EA5E9`) — teks tombol `#FFFFFF`
4. `Indigo` (`#6366F1`) — teks tombol `#FFFFFF`
5. `Amber` (`#F59E0B`) — **Smart Contrast:** wajib teks gelap `#07281E` di atas tombol solid

### 4 Preset Latar Ambien & Personalisasi Lain
- **Latar Ambien:** `Minimal`, `Aurora`, `Midnight`, `Forest`.
- **Kepadatan Kartu:** `Nyaman` (padding `16px`, gap `14px`) & `Ringkas` (padding `12px`, gap `10px`).
- **Bahasa:** `Indonesia (ID)` & `English (EN)` (berubah *live*).

---

## 3. Tipografi & Ergonomi Layar 360px
- **UI & Heading:** `Plus Jakarta Sans` (400–800).
- **Badge, Versi, Nomor Kartu & Rumus:** `JetBrains Mono`.
- **Aturan Angka (WAJIB):** Seluruh nominal uang wajib `FontFeature.tabularFigures()` (`tabular-nums`) dengan `letterSpacing: -0.02`.
- **Format Angka Kompak di Kartu Kecil:** Pada grid 2 kolom (seperti *Total Saldo*, *Arus Kas*, *Utang CC*), tampilkan format kompak (`Rp 24,5 jt` / `Rp 1,25 M`) agar aman di lebar layar `360px`. Angka penuh ditampilkan di *Hero Card* (dengan `FittedBox.scaleDown`) dan halaman detail.

---

## 4. Arsitektur Navigasi & Tata Letak Layar
- **Floating Capsule Bottom Nav Bar:** 4 tab + 1 FAB tengah:
  `[ Hari Ini ]` · `[ Dompet ]` · **`( + )`** · `[ Komitmen ]` · `[ Bedah ]`
- **Header Persisten:** Sapaan + status sync (`● Tersinkron`), tombol **Cari (`🔍`)**, tombol **Privacy Mode (`👁️`)**, dan **Avatar Profil** (bercincin aksen + badge gear) yang membuka rute Profil & Pengaturan.
- **Apple Wallet Vertical Stacked Card Deck (Tab Dompet):**
  - Kartu tersusun vertikal saling mengintip (`62px` peek), bukan *horizontal carousel*.
  - Tap kartu mana saja → kartu meluncur mulus ke atas (`y = 0`), kartu lain merapat ke tumpukan mini di bawah, dan panel detail muncul di bawah kartu aktif.
  - **Grouped Multi-Pocket:** Sub-pocket bank digital (seperti *Bank Jago · 4 Pocket*) dikelompokkan dalam **1 kartu grup** agar tumpukan tetap ideal (4–6 kartu) dan sub-pocket tampil saat kartu di-*expand*.

---

## 5. Standar Animasi 60/120fps (GPU-Composited)
- **Aturan Emas:** Hanya animasikan properti GPU (`Transform.translate`, `Transform.scale`, `Opacity`). **Dilarang** menganimasikan properti *layout* (`height`, `padding`, `margin`) atau memasang `BackdropFilter` di atas kartu yang sedang bergerak.
- **Kurva Standar:**
  - Kurva iOS / Apple Wallet / Cupertino Push: `Cubic(0.32, 0.72, 0.0, 1.0)` (`420ms–440ms`).
  - Kurva Tab & Segmented Glider: `Cubic(0.22, 1.0, 0.36, 1.0)` (`280ms–320ms`).
  - Tactile Press: `scale(0.96)` (`160ms`) + `HapticFeedback.lightImpact()`.
- **Pola Transisi Wajib:**
  1. **Directional Shared-Axis** saat pindah antar 4 tab bawah + **Gliding Pill** di kapsul navigasi.
  2. **Cupertino Push + Parallax (`-25%`)** saat masuk dari layar utama → Profil & Pengaturan → Changelog / About.
  3. **iOS Sheet Scale-Back (`scale(0.96)`)** pada layar belakang saat Modal Bottom Sheet terbuka.
  4. **Animated Rolling Counter** saat nominal *Jatah Harian* berubah.
  5. **Undo Snackbar (4 detik)** mengambang di atas kapsul navigasi untuk aksi cepat (Tandai Lunas, Hapus, Dismiss Nudge).

---

## 6. UI States
- **Loading:** *Shimmer Skeleton* identik bentuk kartu Bento (tanpa kilatan `Rp 0`).
- **Empty State (Mulai dari 0):** 2-CTA langsung (*Impor e-Statement PDF* & *Catat Manual <3 Detik*).
- **Deficit State:** Hero Card berubah ke tema *Rose* dengan `Rp 0 / hari` dan tombol aksi.
- **Privacy Mode:** Masking `Rp ••••••` instan tanpa *layout shift*.