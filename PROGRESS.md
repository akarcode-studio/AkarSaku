# PROGRESS.md — Log Progres AkarSaku

> **Instruksi untuk Agent (Antigravity):** Perbarui file ini setiap akhir sesi kerja. Catat apa yang sudah selesai, keputusan teknis penting, *blocker* (jika ada), dan langkah pertama untuk sesi berikutnya.

---

## Status Terkini
- **Fase Aktif:** Fase 0 — Fondasi, Keamanan & Design System
- **Tugas Berikutnya:** `0.1` Setup/rebranding identitas app ke **AkarSaku** (`com.akarcode.akarsaku`) dan rapikan struktur `lib/features/`
- **Kesehatan Build:** Belum dijalankan (`flutter analyze` · `flutter test`)

---

## Ringkasan Progres per Fase
| Fase | Status | Catatan |
|---|---|---|
| **Fase 0:** Fondasi, Keamanan & Design System | ⏳ Belum mulai | Siap eksekusi |
| **Fase 1:** Unified Capture Engine (<3 dtk & 8 Parser) | ⬜ Menunggu | Butuh sampel PDF asli untuk uji regresi |
| **Fase 2:** Layar Hari Ini (Home Bento) | ⬜ Menunggu | — |
| **Fase 3:** Dompet, Kartu Visual & Kartu Kredit | ⬜ Menunggu | — |
| **Fase 4:** Komitmen, Budget & Tabungan | ⬜ Menunggu | — |
| **Fase 5:** Bedah Pengeluaran, Laporan PDF & Polish | ⬜ Menunggu | — |

---

## Log Sesi

### 2026-12-06 — Inisialisasi Dokumentasi & Desain
- **Selesai:**
  - Penggabungan konsep *Jatah* + *FinApp* menjadi **AkarSaku** (*by Akarcode Studio*).
  - Prototipe UI interaktif *Clean Frosted Bento* disetujui.
  - Seluruh dokumen fondasi (`GEMINI.md`, `plan.md`, `SPEC.md`, `TASKS.md`, `DESIGN.md`, `SCHEMA.md`, `SECURITY.md`, `README.md`) selesai disusun.
- **Keputusan Teknis:**
  - Basis kode dikunci di **Flutter 3.50+ (Dart 3.14+)** agar parser PDF (Syncfusion) langsung berjalan di Android & iOS.
  - Nominal uang wajib disimpan sebagai `int` (Rupiah / satuan terkecil).
- **Langkah Sesi Berikutnya:**
  - Eksekusi `TASKS.md` mulai dari **0.1** hingga **0.5**.