import 'statement_models.dart';

/// Deteksi bank dari teks header dokumen (heuristik kata kunci).
abstract final class BankDetector {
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

  /// Periksa ~2000 karakter pertama (area header).
  static BankCode? detect(String text) {
    final head = text.length > 2000 ? text.substring(0, 2000) : text;
    for (final (code, re) in _patterns) {
      if (re.hasMatch(head)) return code;
    }
    return null;
  }
}
