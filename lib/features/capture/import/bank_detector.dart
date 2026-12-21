import 'statement_models.dart';

/// Deteksi bank dari teks e-statement (heuristik kata kunci).
abstract final class BankDetector {
  static RegExp _re(String p) => RegExp(p, caseSensitive: false);

  /// Tanda tangan format (unik per layout, bukan sekadar nama bank) — dicek di
  /// seluruh teks dan langsung menang.
  static final List<(BankCode, RegExp)> _signatures = [
    (BankCode.jago, _re(r'PT Bank Jago Tbk|www\.jago\.com')),
    (BankCode.bri, _re(r'e-StatementBRImo|STATEMENT OF FINANCIAL TRANSACTION')),
    (BankCode.bca, _re(r'BCA berhak setiap saat|REKENING TAHAPAN')),
    (
      BankCode.honest,
      _re(r'Honest Card|PT Honest Financial Technologies|akun Honest'),
    ),
    (
      BankCode.seabank,
      _re(r'NO\.?\s*REKENING\s+SEABANK|cs@seabank\.co\.id|aplikasi\s+SeaBank'),
    ),
  ];

  /// Nama bank. Keterangan transaksi sering menyebut bank lain
  /// (mis. "BI-FAST ke BANK MANDIRI"), jadi yang dipilih adalah kecocokan
  /// paling awal: nama bank pemilik rekening ada di header.
  // Urutan penting saat posisi sama: yang lebih spesifik lebih dulu.
  static final List<(BankCode, RegExp)> _names = [
    (BankCode.jago, _re(r'bank\s*jago|\bjago\b')),
    (BankCode.jenius, _re(r'\bjenius\b')),
    (BankCode.seabank, _re(r'sea\s*bank')),
    (BankCode.superbank, _re(r'super\s*bank')),
    (BankCode.blu, _re(r'\bblu\b|bank\s+digital\s+bca|bca\s+digital')),
    (BankCode.raya, _re(r'bank\s+raya')),
    (BankCode.neo, _re(r'bank\s+neo|neo\s*commerce|neobank')),
    (BankCode.allo, _re(r'allo\s*bank')),
    (BankCode.lineBank, _re(r'line\s*bank|\bkeb\s+hana|hana\s+bank')),
    (BankCode.krom, _re(r'\bkrom\b')),
    (BankCode.bsi, _re(r'bank\s+syariah\s+indonesia|\bBSI\b')),
    (BankCode.muamalat, _re(r'muamalat')),
    (BankCode.btn, _re(r'bank\s+tabungan\s+negara|\bBTN\b')),
    (BankCode.bankDki, _re(r'bank\s+dki')),
    (BankCode.bjb, _re(r'bank\s+bjb|bank\s+jawa\s+barat')),
    (BankCode.jatim, _re(r'bank\s+jatim|bank\s+jawa\s+timur')),
    (BankCode.jateng, _re(r'bank\s+jateng|bank\s+jawa\s+tengah')),
    (BankCode.cimb, _re(r'cimb\s*niaga|\bcimb\b|\bocto\s+mobile')),
    (BankCode.permata, _re(r'permata\s*bank|bank\s+permata')),
    (BankCode.danamon, _re(r'danamon')),
    (BankCode.ocbc, _re(r'\bocbc\b')),
    (BankCode.maybank, _re(r'maybank')),
    (BankCode.panin, _re(r'panin\s*bank|bank\s+panin')),
    (BankCode.mega, _re(r'bank\s*mega\b')),
    (BankCode.sinarmas, _re(r'bank\s*sinarmas')),
    (BankCode.uob, _re(r'\bUOB\b|\btmrw\b')),
    (BankCode.dbs, _re(r'\bDBS\b|digibank')),
    (BankCode.hsbc, _re(r'\bHSBC\b')),
    (BankCode.btpn, _re(r'\bBTPN\b')),
    (BankCode.bca, _re(r'bank\s+central\s+asia|\bBCA\b|klikbca|myBCA')),
    (BankCode.bri, _re(r'bank\s+rakyat\s+indonesia|\bBRI\b|brimo')),
    (BankCode.bni, _re(r'bank\s+negara\s+indonesia|\bBNI\b|wondr')),
    (BankCode.mandiri, _re(r'bank\s+mandiri|\blivin\b|\bmandiri\b')),
  ];

  /// Area header — nama bank pemilik rekening hampir selalu muncul di sini.
  static const _headLength = 1500;

  static BankCode? detect(String text) {
    for (final (code, re) in _signatures) {
      if (re.hasMatch(text)) return code;
    }
    final head = text.length > _headLength
        ? text.substring(0, _headLength)
        : text;
    return _earliest(head) ?? _earliestLegalName(text);
  }

  static BankCode? _earliest(String text) {
    BankCode? best;
    var bestAt = text.length;
    for (final (code, re) in _names) {
      final m = re.firstMatch(text);
      if (m != null && m.start < bestAt) {
        best = code;
        bestAt = m.start;
      }
    }
    return best;
  }

  /// Fallback untuk PDF yang nama banknya hanya ada di footer: cari bentuk
  /// badan hukum "PT Bank …" yang jarang muncul di keterangan transaksi.
  static BankCode? _earliestLegalName(String text) {
    final legal = RegExp(
      r'PT\.?\s+(?:Bank\s+)?[A-Za-z .]{2,40}?(?:Tbk|\(Persero\)|Indonesia)',
      caseSensitive: false,
    );
    for (final m in legal.allMatches(text)) {
      final code = _earliest(m.group(0)!);
      if (code != null) return code;
    }
    return null;
  }
}
