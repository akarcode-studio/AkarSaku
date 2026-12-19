import 'package:flutter/services.dart';

/// Format angka integer menjadi string ribuan Indonesia (mis. `1633350` → `1.633.350`).
String formatRupiahInput(int value) {
  final neg = value < 0;
  final digits = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  return neg ? '-$buf' : buf.toString();
}

/// Parse string input ribuan (mis. `1.633.350` atau `-500.000`) ke `int`.
int parseRupiahInput(String text, {bool allowNegative = false}) {
  final trimmed = text.trim();
  final neg = allowNegative && trimmed.startsWith('-');
  final digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return 0;
  final val = int.tryParse(digits) ?? 0;
  return neg ? -val : val;
}

/// `TextInputFormatter` yang otomatis memformat nominal Rupiah dengan pemisah
/// ribuan titik (`.`) secara real-time saat mengetik.
class RupiahInputFormatter extends TextInputFormatter {
  final bool allowNegative;
  const RupiahInputFormatter({this.allowNegative = false});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    if (raw.isEmpty) return newValue;
    final neg = allowNegative && raw.trimLeft().startsWith('-');
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return neg
          ? const TextEditingValue(
              text: '-',
              selection: TextSelection.collapsed(offset: 1),
            )
          : const TextEditingValue(
              text: '',
              selection: TextSelection.collapsed(offset: 0),
            );
    }
    // Hilangkan leading zero kecuali tunggal '0'
    final normalized = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final parsed = int.tryParse(normalized);
    if (parsed == null) return oldValue;
    final formatted = formatRupiahInput(neg ? -parsed : parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
