# SECURITY.md — Kebijakan Keamanan & Privasi AkarSaku

Standar keamanan wajib untuk melindungi data keuangan pribadi pengguna di **AkarSaku**.

---

## 1. Isolasi Data & Firestore Security Rules
- Seluruh akses baca/tulis ke `users/{uid}/**` **WAJIB** memverifikasi `request.auth != null && request.auth.uid == uid`.
- Tolak secara default (`allow read, write: if false;`) untuk seluruh path lain yang tidak terdaftar.
- Validasi tipe data di *rules*:
  - `amount` dan `balance` wajib bertipe `int`.
  - `type` wajib termasuk dalam enum yang diizinkan.
- Setiap perubahan pada `firestore.rules` wajib lolos uji otomatis menggunakan **Firebase Emulator** (`@firebase/rules-unit-testing`).

---

## 2. Autentikasi & Kunci Perangkat
- **Firebase Auth + MFA:** Gunakan MFA bawaan Firebase (bukan sekadar pengecekan TOTP lokal setelah login selesai).
- **Biometrik Lokal:** Sediakan kunci aplikasi menggunakan Face ID / Touch ID / Sidik Jari (`local_auth`) saat aplikasi dibuka kembali dari *background*.

---

## 3. Privacy Mode Global
- State `privacyModeProvider` berlaku menyeluruh di aplikasi:
  - Semua widget nominal wajib memakai `PrivacyAmountText` (menampilkan `Rp ••••••` saat aktif).
  - **Notifikasi Lokal:** Dilarang menyertakan angka nominal pada teks notifikasi saat *Privacy Mode* aktif.
  - **App Switcher Blur (Opsional):** Buramkan layar saat aplikasi masuk *recent apps* di Android/iOS.

---

## 4. Penanganan File Sensitif & Backup
- **Impor PDF E-Statement:** Seluruh proses ekstraksi teks dan *parsing* PDF dilakukan **100% lokal di perangkat** (*on-device*). File PDF mutasi mentah tidak pernah diunggah ke server eksternal.
- **Backup Terenkripsi:** File backup lokal dienkripsi menggunakan **AES-256-GCM** dengan derivasi kunci `scrypt` / PBKDF2 dari *passphrase* pengguna.
- **Zero Sensitive Logging:** Dilarang mencetak saldo, nominal transaksi, nomor kartu, atau teks mentah PDF mutasi ke `debugPrint` / *console log* pada build rilis.
- **Rahasia & Konfigurasi:** Jangan pernah *commit* file kredensial (`.env`, `google-services.json` produksi jika sensitif, *keystore*) ke repositori publik.