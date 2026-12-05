/// Utilitas parsing angka & tanggal e-statement (semua ke `int` sen).
abstract final class ParseUtils {
  /// Format Inggris: `2,000,000.00` → 200000000 (sen). `-1,234.50` → -123450.
  static int enCents(String s) => _cents(s.replaceAll(',', ''), '.');

  /// Format Indonesia: `2.000.000,00` → 200000000 (sen). Tanpa desimal: `0` → 0.
  static int idCents(String s) => _cents(s.replaceAll('.', ''), ',');

  static int _cents(String s, String dec) {
    var t = s.trim().replaceAll(' ', '');
    var neg = false;
    if (t.startsWith('-')) {
      neg = true;
      t = t.substring(1);
    } else if (t.startsWith('+')) {
      t = t.substring(1);
    }
    final parts = t.split(dec);
    final whole = int.parse(parts[0].isEmpty ? '0' : parts[0]);
    var frac = 0;
    if (parts.length > 1) {
      final f = ('${parts[1]}00').substring(0, 2);
      frac = int.parse(f);
    }
    final v = whole * 100 + frac;
    return neg ? -v : v;
  }

  /// Regex angka format Inggris dengan ribuan koma & 2 desimal.
  static const en = r'\d{1,3}(?:,\d{3})*\.\d{2}';

  /// Regex angka format Indonesia dengan ribuan titik & 2 desimal.
  static const id = r'\d{1,3}(?:\.\d{3})*,\d{2}';

  static const _idMonths = {
    'JANUARI': 1,
    'FEBRUARI': 2,
    'MARET': 3,
    'APRIL': 4,
    'MEI': 5,
    'JUNI': 6,
    'JULI': 7,
    'AGUSTUS': 8,
    'SEPTEMBER': 9,
    'OKTOBER': 10,
    'NOVEMBER': 11,
    'DESEMBER': 12,
  };
  static const _enShort = {
    'JAN': 1,
    'FEB': 2,
    'MAR': 3,
    'APR': 4,
    'MAY': 5,
    'JUN': 6,
    'JUL': 7,
    'AUG': 8,
    'SEP': 9,
    'OCT': 10,
    'NOV': 11,
    'DEC': 12,
    'MEI': 5,
    'AGU': 8,
    'AGS': 8,
    'OKT': 10,
    'DES': 12,
  };

  static int? monthFromIndonesian(String name) => _idMonths[name.toUpperCase()];
  static int? monthFromShort(String name) =>
      _enShort[name.toUpperCase().substring(
        0,
        name.length < 3 ? name.length : 3,
      )];

  /// `1234567890` → `•••• 7890`.
  static String maskAccount(String number) {
    final digits = number.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 4) return digits;
    return '•••• ${digits.substring(digits.length - 4)}';
  }

  /// Rapikan spasi & entitas HTML sederhana.
  static String clean(String s) => s
      .replaceAll('&#43;', '+')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
