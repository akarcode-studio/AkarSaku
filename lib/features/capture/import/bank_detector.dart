import 'statement_models.dart';

/// Deteksi bank dari teks header dokumen (heuristik kata kunci).
abstract final class BankDetector {
  /// Tanda tangan kuat (unik per format) — dicek di seluruh teks.
  static final List<(BankCode, RegExp)> _strong = [
    (
      BankCode.jago,
      RegExp(r'PT Bank Jago Tbk|www\.jago\.com', caseSensitive: false),
    ),
    (
      BankCode.bri,
      RegExp(
        r'e-StatementBRImo|STATEMENT OF FINANCIAL TRANSACTION|Bank Rakyat Indonesia',
        caseSensitive: false,
      ),
    ),
    (
      BankCode.bca,
      RegExp(
        r'BCA berhak setiap saat|REKENING TAHAPAN|Bank Central Asia Tbk',
        caseSensitive: false,
      ),
    ),
    (
      BankCode.seabank,
      RegExp(
        r'NO\.?\s*REKENING\s+SEABANK|cs@seabank\.co\.id|aplikasi\s+SeaBank',
        caseSensitive: false,
      ),
    ),
  ];

  /// Kata kunci umum — hanya dicek di area header (awal dokumen).
  // Urutan penting: pola yang lebih spesifik lebih dulu.
  static final List<(BankCode, RegExp)> _patterns = [
    (BankCode.jago, RegExp(r'bank\s*jago|\bjago\b', caseSensitive: false)),
    (BankCode.jenius, RegExp(r'\bjenius\b', caseSensitive: false)),
    (BankCode.seabank, RegExp(r'sea\s*bank', caseSensitive: false)),
    (BankCode.superbank, RegExp(r'super\s*bank', caseSensitive: false)),
    (
      BankCode.bca,
      RegExp(r'bank\s+central\s+asia|\bBCA\b|klikbca', caseSensitive: false),
    ),
    (
      BankCode.bri,
      RegExp(r'bank\s+rakyat\s+indonesia|\bBRI\b|brimo', caseSensitive: false),
    ),
    (
      BankCode.bni,
      RegExp(r'bank\s+negara\s+indonesia|\bBNI\b', caseSensitive: false),
    ),
    (BankCode.mandiri, RegExp(r'bank\s+mandiri|livin', caseSensitive: false)),
  ];

  static BankCode? detect(String text) {
    for (final (code, re) in _strong) {
      if (re.hasMatch(text)) return code;
    }
    // Periksa ~600 karakter pertama (area header).
    final head = text.length > 600 ? text.substring(0, 600) : text;
    for (final (code, re) in _patterns) {
      if (re.hasMatch(head)) return code;
    }
    return null;
  }
}
