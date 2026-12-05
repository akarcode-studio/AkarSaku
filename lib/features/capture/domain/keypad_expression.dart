/// Model keypad kalkulator untuk Catat Cepat (`0-9`, `000`, `+`, `-`, ⌫).
/// Seluruh perhitungan memakai `int` — tidak ada floating point.
class KeypadExpression {
  const KeypadExpression([this.raw = '']);

  /// Representasi mentah, mis. `25000+12000-3000`.
  final String raw;

  static const int maxDigitsPerTerm = 13; // < 10 triliun

  bool get isEmpty => raw.isEmpty;
  bool get hasOperator => raw.contains(RegExp(r'[+\-]'));

  String get _lastTerm {
    final i = raw.lastIndexOf(RegExp(r'[+\-]'));
    return i < 0 ? raw : raw.substring(i + 1);
  }

  bool get _endsWithOperator => raw.endsWith('+') || raw.endsWith('-');

  KeypadExpression pressDigit(String d) {
    assert(RegExp(r'^(\d|000)$').hasMatch(d));
    final term = _lastTerm;
    // Tidak boleh angka nol di depan (mis. `0005`).
    if (term.isEmpty && (d == '0' || d == '000')) return this;
    if (term.length + d.length > maxDigitsPerTerm) return this;
    return KeypadExpression(raw + d);
  }

  KeypadExpression pressOperator(String op) {
    assert(op == '+' || op == '-');
    if (raw.isEmpty) return this;
    if (_endsWithOperator) {
      return KeypadExpression(raw.substring(0, raw.length - 1) + op);
    }
    return KeypadExpression(raw + op);
  }

  KeypadExpression backspace() =>
      raw.isEmpty ? this : KeypadExpression(raw.substring(0, raw.length - 1));

  KeypadExpression clear() => const KeypadExpression();

  /// Hasil evaluasi kiri→kanan. Operator menggantung di akhir diabaikan.
  int get value {
    var total = 0;
    var sign = 1;
    var buf = StringBuffer();
    void flush() {
      if (buf.isNotEmpty) total += sign * int.parse(buf.toString());
      buf = StringBuffer();
    }

    for (final ch in raw.split('')) {
      if (ch == '+' || ch == '-') {
        flush();
        sign = ch == '+' ? 1 : -1;
      } else {
        buf.write(ch);
      }
    }
    flush();
    return total;
  }

  /// Nominal transaksi valid harus > 0.
  bool get isValidAmount => value > 0;

  /// Tampilan dengan pemisah ribuan: `25.000 + 12.000`.
  String get display {
    if (raw.isEmpty) return '0';
    final out = StringBuffer();
    var buf = '';
    void flush() {
      if (buf.isNotEmpty) out.write(_group(buf));
      buf = '';
    }

    for (final ch in raw.split('')) {
      if (ch == '+' || ch == '-') {
        flush();
        out.write(' ${ch == '-' ? '−' : '+'} ');
      } else {
        buf += ch;
      }
    }
    flush();
    return out.toString();
  }

  static String _group(String digits) {
    final b = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) b.write('.');
      b.write(digits[i]);
    }
    return b.toString();
  }
}
