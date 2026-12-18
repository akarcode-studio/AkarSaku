# DESIGN.md — Sistem Desain "Clean Frosted Bento" (AkarSaku)

Panduan visual, *design tokens*, komponen, dan perilaku interaksi untuk **AkarSaku** (*by Akarcode Studio*).

---

## 1. Filosofi Visual
- **Clean & Calm:** Dominasi ruang bernapas dan permukaan solid agar angka keuangan mudah dipindai dalam < 3 detik.
- **Restrained Glassmorphism:** Efek blur (`BackdropFilter` sigma `20.0`) **dibatasi hanya pada 3 elemen** agar *frame rate* tetap mulus 60/120Hz:
  1. `FrostedHeroCard` (Jatah Harian)
  2. `FloatingCapsuleNavBar` (Navigasi bawah)
  3. `CaptureBottomSheet` (Modal Catat Cepat & Impor PDF)
- **Semua kartu lain** (daftar transaksi, Bento 2×2, budget, analitik) menggunakan permukaan **solid** dengan border `1px`.

---

## 2. Color Tokens
| Token | Light Mode | Dark Mode | Penggunaan |
|---|---|---|---|
| `bgCanvas` | `#F6F7F9` (Alabaster) | `#0B0C0E` (Obsidian) | Latar utama layar |
| `bgCard` | `#FFFFFF` | `#14161A` | Kartu Bento & list solid |
| `borderSubtle` | `rgba(15, 23, 42, 0.08)` | `rgba(255, 255, 255, 0.09)` | Border kartu 1px |
| `textPrimary` | `#0F172A` | `#F8FAFC` | Heading & nominal utama |
| `textMuted` | `#64748B` | `#94A3B8` | Label, waktu, subteks |
| `brandEmerald` | `#10B981` | `#10B981` | Status aman, CTA aktif, tabungan |
| `brandDeep` | `#0B3C2D` | `#0B3C2D` | Identitas Akarcode Studio |
| `semanticAmber` | `#F59E0B` | `#F59E0B` | Budget ≥80%, saldo belum cocok, nudge |
| `semanticRose` | `#F43F5E` | `#F43F5E` | Overbudget, defisit, utang, kebocoran |

### 4 Preset Latar Ambien
- `Minimal` — Polos (`bgCanvas` murni)
- `Aurora` — Radial glow halus Emerald + Sky (opacity 12–18%)
- `Midnight` — Radial glow halus Indigo + Cyan
- `Forest` — Radial glow halus Deep Emerald + Teal

---

## 3. Tipografi & Skala
- **Font Utama:** `Plus Jakarta Sans` (Regular 400, Medium 500, SemiBold 600, Bold 700, ExtraBold 800).
- **Aturan Angka (WAJIB):** Seluruh nominal uang wajib menggunakan `fontFeatures: [FontFeature.tabularFigures()]` dan `letterSpacing: -0.02`.
- **Responsivitas 360px:** Gunakan `FittedBox(fit: BoxFit.scaleDown)` pada nominal besar (Hero & Net Worth) agar angka miliaran (`Rp 9.999.999.999`) tidak pernah *overflow*.

---

## 4. Radius, Spacing & Motion
- **Border Radius:**
  - Hero Card: `26px` | Bento Card: `22px` | Small Card / Input: `16px` | Capsule Nav / Pill: `999px`
- **Spacing:** Grid dasar `4px` (padding layar horizontal `16px`, jarak antar kartu Bento `12px`).
- **Motion & Haptic:**
  - Transisi tab & *bottom sheet*: `Curves.easeOutCubic` (`320ms–400ms`).
  - *Haptic feedback*: `HapticFeedback.lightImpact()` pada tombol keypad kalkulator dan `mediumImpact()` saat transaksi tersimpan.

---

## 5. UI States (Wajib Ada di Setiap Layar)
- **Loading:** *Skeleton shimmer* dengan bentuk identik kartu Bento (*zero layout shift*).
- **Empty State:** Ilustrasi ikon minimalis + 1 kalimat panduan + 1 tombol CTA langsung (misal *"Impor PDF Mutasi"* atau *"Catat Transaksi Pertama"*).
- **Error State:** Banner halus dengan pesan yang ramah + tombol *Coba Lagi*.
- **Privacy Mode:** Seluruh nominal diganti `Rp ••••••` secara instan tanpa mengubah tata letak kartu.