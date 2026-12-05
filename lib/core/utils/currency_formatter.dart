/// Formatter nominal uang. Semua nominal disimpan sebagai `int` dalam
/// satuan terkecil mata uang (Rupiah untuk IDR, sen untuk USD, dst).
abstract final class CurrencyFormatter {
  static const String masked = 'Rp ••••••';

  /// Jumlah digit desimal (minor unit) per mata uang ISO 4217.
  static int minorDigits(String currency) => switch (currency) {
        'IDR' || 'JPY' || 'KRW' || 'VND' => 0,
        _ => 2,
      };

  static String symbol(String currency) => switch (currency) {
        'IDR' => 'Rp',
        'USD' => r'US$',
        'SGD' => r'S$',
        'EUR' => '€',
        'JPY' => '¥',
        'GBP' => '£',
        'MYR' => 'RM',
        _ => currency,
      };

  /// Contoh: `format(9999999999)` → `Rp 9.999.999.999`;
  /// `format(-125000)` → `-Rp 125.000`; `format(1050, currency: 'USD')` → `US$ 10,50`.
  static String format(int amount, {String currency = 'IDR', bool signed = false}) {
    final digits = minorDigits(currency);
    final negative = amount < 0;
    final abs = amount.abs();
    final major = digits == 0 ? abs : abs ~/ _pow10(digits);
    final minor = digits == 0 ? 0 : abs % _pow10(digits);

    final buf = StringBuffer(groupThousands(major));
    if (digits > 0) {
      buf
        ..write(',')
        ..write(minor.toString().padLeft(digits, '0'));
    }
    final sign = negative ? '-' : (signed && amount > 0 ? '+' : '');
    return '$sign${symbol(currency)} $buf';
  }

  /// Versi ringkas untuk chip/axis: `1,2 jt`, `350 rb`, `2,5 M`.
  static String compact(int amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    String fmt(double v) {
      final s = v.toStringAsFixed(v >= 100 || v == v.roundToDouble() ? 0 : 1);
      return s.replaceAll('.', ',');
    }

    if (abs >= 1000000000) return '${sign}Rp ${fmt(abs / 1e9)} M';
    if (abs >= 1000000) return '${sign}Rp ${fmt(abs / 1e6)} jt';
    if (abs >= 1000) return '${sign}Rp ${fmt(abs / 1e3)} rb';
    return '${sign}Rp $abs';
  }

  /// `1234567` → `1.234.567`
  static String groupThousands(int n) {
    final s = n.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return n < 0 ? '-$buf' : buf.toString();
  }

  static int _pow10(int d) {
    var r = 1;
    for (var i = 0; i < d; i++) {
      r *= 10;
    }
    return r;
  }
}
