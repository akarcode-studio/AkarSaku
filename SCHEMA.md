# SCHEMA.md — Skema Firestore & Alur Data AkarSaku

Referensi struktur koleksi Cloud Firestore, tipe data, indeks, dan alur pemrosesan data untuk **AkarSaku**.

---

## 1. Hierarki Koleksi Firestore
Seluruh data pengguna diisolasi di bawah dokumen `users/{uid}`:

```text
users/{uid}
├── profile (fields di root doc: displayName, incomeType, paydayDate, displayCurrency, privacyMode, themePreset)
├── accounts/{accountId}
├── transactions/{txId}
├── commitments/{commitmentId}
├── budgets/{budgetId}
├── goals/{goalId}
├── categories/{categoryId}
└── monthly_summaries/{yyyy-MM}   # Pra-agregasi untuk hemat Firestore reads
```

---

## 2. Detail Field per Koleksi

> **Aturan Tipe Data:** Semua nominal uang wajib **`int`** (Rupiah / satuan terkecil mata uang). Semua tanggal wajib **`Timestamp`**.

### `accounts/{accountId}`
| Field | Tipe | Keterangan |
|---|---|---|
| `name` | `string` | Nama akun (misal `"BCA Tahapan"`, `"Bank Jago"`) |
| `type` | `string` | `'bank' \| 'ewallet' \| 'cash' \| 'credit_card' \| 'debt'` |
| `currency` | `string` | Kode ISO 4217 (default `'IDR'`) |
| `balance` | `int` | Saldo berjalan (negatif untuk tagihan CC/utang) |
| `order` | `int` | Urutan tampilan (*drag-to-reorder*) |
| `maskedNumber` | `string?` | Nomor hiasan samaran (maks 12 digit) |
| `expiry` | `string?` | Format `MM/YY` |
| `cardTheme` | `string` | Preset gradient/kaca atau path lokal |
| `completenessPct` | `int` | Skor kelengkapan catatan (`0–100`) |
| `lastReconciledAt` | `Timestamp?` | Terakhir kali saldo dicocokkan |
| `ccMeta` | `map?` | Khusus CC: `billingDate`, `dueDate`, `rewardCapMonthly`, `consecutiveFullPaidCycles`, `isLooseDebtMode`, + `rewardEarnedThisMonth: int`, `rewardRatesBps: map<categoryId,int>` (1% = 100 bps), `defaultRewardBps: int`, `creditLimit: int`, `monthlyInterestBps: int` |
| `bankCode` | `string?` | Kode bank untuk impor e-statement (`BCA`, `JAGO`, ...) |

### `transactions/{txId}`
| Field | Tipe | Keterangan |
|---|---|---|
| `accountId` | `string` | Referensi ke `accounts/{accountId}` |
| `type` | `string` | `'expense' \| 'income' \| 'transfer'` |
| `amount` | `int` | Nilai absolut positif (`> 0`) |
| `currency` | `string` | Mata uang transaksi |
| `categoryId` | `string` | Referensi kategori |
| `title` | `string` | Nama merchant / deskripsi singkat |
| `note` | `string?` | Catatan opsional |
| `date` | `Timestamp` | Waktu transaksi |
| `isVerifiedByPdf` | `bool` | `true` jika cocok/berasal dari e-statement PDF |
| `pairedTransferId` | `string?` | ID transaksi pasangan untuk transfer antar rekening sendiri |
| `mood` | `string?` | Tag suasana hati opsional untuk *Bedah Pengeluaran* |

### `commitments/{commitmentId}`
- `title: string`, `type: 'bill' | 'installment' | 'paylater' | 'subscription'`
- `amount: int`, `frequency: 'daily' | 'weekly' | 'monthly' | 'yearly' | 'once'`
- `nextDueDate: Timestamp`, `remainingTenor: int?`, `isPaidThisCycle: bool`

### `budgets/{budgetId}`
- `categoryId: string`, `limitAmount: int`, `period: 'weekly' | 'monthly' | 'yearly'`
- `alert80Sent: bool`, `alert100Sent: bool`

### `goals/{goalId}`
- `title: string`, `targetAmount: int`, `currentAmount: int`, `monthlyContribution: int`
- `payYourselfFirstPct: int?`, `isEmergencyFund: bool`

---

## 3. Alur Data Impor E-Statement PDF
```text
[File PDF/CSV]
   │
   ▼
[BankDetector & Parser (8 Bank)] ──► Ekstrak rows + saldoAwal + saldoAkhir
   │
   ▼
[BalanceValidator] ──► Cek: saldoAwal + ΣKredit - ΣDebit == saldoAkhir
   │
   ▼
[Deduplication & TransferPairing]
   ├─ Cocok manual (±1 hari & nominal sama) ──► Status: MERGE (set isVerifiedByPdf = true)
   ├─ Keluar/Masuk nominal sama antar akun   ──► Status: TRANSFER PAIR
   └─ Tidak ada pasangan                     ──► Status: BARU (+ tebak kategori)
   │
   ▼
[Staging Review Screen] ──► User koreksi kategori / uncheck item
   │
   ▼
[Firestore WriteBatch] ──► Commit atomik + update saldo akun
```