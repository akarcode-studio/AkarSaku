# SPEC.md — Spesifikasi Teknis & Aturan Bisnis AkarSaku

Dokumen ini menjadi *single source of truth* untuk rumus finansial, skema data Firestore, alur parser e-statement, dan penanganan *edge cases* di **AkarSaku**.

---

## 1. Rumus Finansial Inti

### 1.1 Jatah Harian (*Daily Safe-to-Spend*)
Menghitung nominal aman yang boleh dibelanjakan hari ini tanpa mengganggu tabungan, utang kartu kredit, maupun tagihan hingga gajian berikutnya:

$$
\text{Saldo Bebas} = \text{Saldo Likuid} - \text{Alokasi Goal} - \text{Tagihan CC Berjalan} - \text{Tagihan \& Cicilan s/d Gajian}
$$

$$
\text{Jatah Harian} = \left\lfloor \frac{\max(0,\ \text{Saldo Bebas})}{\max(1,\ \text{Sisa Hari s/d Gajian})} \times (1 - r) \right\rfloor
$$

- **Faktor Cadangan ($r$):**
  - Penghasilan Tetap: $r = 0.10$ (10%)
  - Penghasilan Campuran: $r = 0.15$ (15%)
  - Penghasilan Tidak Tentu: $r = 0.20$ (20%)
- **Edge Case:** Jika $\text{Saldo Bebas} \le 0$, tampilkan `Rp 0` dengan status semantik **Rose** (*"Defisit / Hentikan Pengeluaran Non-Esensial"*) dan tampilkan nominal selisih minusnya di subteks.

### 1.2 Simulator Cicilan Baru
Saat user memasukkan harga barang ($P$) dan tenor bulan ($n \in \{3, 6, 12, 24\}$):

$$
\text{Cicilan Bulanan} = \left\lceil \frac{P}{n} \right\rceil, \qquad \text{Dampak Jatah Harian} = \left\lceil \frac{\text{Cicilan Bulanan}}{30} \right\rceil
$$

### 1.3 Rekomendasi Kartu Terbaik (*Best Card Recommender*)
Skor kartu kredit dihitung dari 3 bobot untuk kategori belanja aktif:
1. **Reward Rate** untuk kategori tersebut (misal cashback/poin).
2. **Sisa Cap Bulanan** (jika cap sudah penuh, skor reward turun ke 0).
3. **Jarak Jatuh Tempo Terjauh** (memaksimalkan *interest-free period*).

### 1.4 Geser Jatuh Tempo Libur Nasional
Jika tanggal jatuh tempo kartu kredit jatuh pada hari Sabtu, Minggu, atau tanggal merah (mengacu pada tabel hari libur nasional Indonesia **2026–2027** di `lib/core/constants/holidays.dart`), tanggal jatuh tempo otomatis digeser ke hari kerja berikutnya (Senin / setelah libur) dengan label indikator `(Auto-Geser)`.

---

## 2. Spesifikasi Impor E-Statement PDF & Deduplikasi

### 2.1 Bank yang Didukung (8 Bank)
`BCA`, `BRI`, `Mandiri`, `BNI`, `SeaBank`, `Superbank`, `Jenius`, dan `Bank Jago` (termasuk identifikasi multi-pocket).

### 2.2 Alur Pipeline (*Staging Flow*)
1. **Extract:** Baca teks PDF lewat Syncfusion PDF (atau parse CSV).
2. **Detect Bank:** Identifikasi format bank otomatis dari header dokumen.
3. **Balance Check:** Validasi apakah $\text{Saldo Awal} + \sum \text{Kredit} - \sum \text{Debit} = \text{Saldo Akhir}$. Jika selisih $\ne 0$, tampilkan banner peringatan kuning agar user memeriksa baris yang terlewat.
4. **Deduplication (Anti-Duplikat):**
   - Bandingkan tiap baris hasil parse terhadap transaksi manual di database pada akun yang sama.
   - Kriteria cocok: `abs(txPdf.date - txManual.date) <= 1 hari` **DAN** `txPdf.amount == txManual.amount`.
   - Status di Staging: `Cocok Manual → Merge`. Saat dikonfirmasi, transaksi manual dipertahankan (tidak digandakan) dan diberi flag `isVerifiedByPdf: true`.
5. **Auto-Pair Transfer:**
   - Jika dalam rentang ±1 hari terdapat transaksi keluar (`-X`) di Akun A dan masuk (`+X`) di Akun B milik user yang sama, tandai sebagai `Transfer Sendiri (Paired)` agar tidak dihitung sebagai pemasukan/pengeluaran di analitik.

---

## 3. Skema Data Firestore (`users/{uid}/...`)

Seluruh nominal uang disimpan sebagai **`int`** (Rupiah / satuan terkecil).

- **`accounts/{accountId}`**
  - `name: string`, `type: 'bank' | 'ewallet' | 'cash' | 'credit_card' | 'debt'`
  - `currency: string` (default `'IDR'`), `balance: int`, `order: int`
  - `maskedNumber?: string`, `expiry?: string`, `cardTheme: string`
  - `lastReconciledAt?: timestamp`, `completenessPct: int`
  - *Khusus CC:* `billingDate: int`, `dueDate: int`, `rewardCapMonthly: int`, `consecutiveFullPaidCycles: int`, `isLooseDebtMode: bool`
- **`transactions/{txId}`**
  - `accountId: string`, `type: 'expense' | 'income' | 'transfer'`
  - `amount: int`, `currency: string`, `categoryId: string`, `title: string`, `note?: string`
  - `date: timestamp`, `isVerifiedByPdf: bool`, `pairedTransferId?: string`, `mood?: string`
- **`commitments/{commitmentId}`**
  - `title: string`, `type: 'bill' | 'installment' | 'paylater' | 'subscription'`
  - `amount: int`, `frequency: 'daily' | 'weekly' | 'monthly' | 'yearly' | 'once'`
  - `nextDueDate: timestamp`, `remainingTenor?: int`, `isPaidThisCycle: bool`
- **`budgets/{budgetId}`**
  - `categoryId: string`, `limitAmount: int`, `period: 'weekly' | 'monthly' | 'yearly'`
  - `alert80Sent: bool`, `alert100Sent: bool`
- **`goals/{goalId}`**
  - `title: string`, `targetAmount: int`, `currentAmount: int`, `monthlyContribution: int`
  - `payYourselfFirstPct?: int`, `isEmergencyFund: bool`

---

## 4. Aturan Privasi & Keamanan
- **Privacy Mode:** Widget `PrivacyAmountText` wajib menjadi satu-satunya komponen penampil nominal uang.
- **Notifikasi Lokal:** Saat `privacyMode == true`, notifikasi tagihan/budget tidak boleh menyebut angka nominal (contoh: *"Tagihan Internet Rumah jatuh tempo besok"* bukan *"Tagihan Rp 425.000..."*).
- **Backup Terenkripsi:** Ekspor lokal memakai enkripsi `AES-256-GCM` dengan derivasi kunci `scrypt`/PBKDF2 dari passphrase user.