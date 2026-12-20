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

/// Parse string input ribuan (mis. `1.633.350` atau `1.633.350,00`) ke `int`.
/// Bagian koma/desimal diabaikan karena IDR tidak memiliki sub-unit.
int parseRupiahInput(String text, {bool allowNegative = false}) {
  final trimmed = text.trim();
  final neg = allowNegative && trimmed.startsWith('-');
  // Ambil hanya bagian sebelum koma desimal, lalu strip non-digit
  final beforeComma = trimmed.split(',').first;
  final digits = beforeComma.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return 0;
  final val = int.tryParse(digits) ?? 0;
  return neg ? -val : val;
}

/// `TextInputFormatter` yang otomatis memformat nominal Rupiah dengan pemisah
/// ribuan titik (`.`) secara real-time saat mengetik.
/// Mendukung input koma desimal (`,xx`) untuk tampilan — nilai disimpan sebagai
/// Rupiah bulat (desimal diabaikan pada `parseRupiahInput`).
class RupiahInputFormatter extends TextInputFormatter {
  final bool allowNegative;
  final bool showDecimal;
  const RupiahInputFormatter({
    this.allowNegative = false,
    this.showDecimal = false,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    if (raw.isEmpty) return newValue;
    final neg = allowNegative && raw.trimLeft().startsWith('-');

    // Pisah bagian integer & desimal
    final parts = raw.split(',');
    final intPart = parts[0];
    final hasDec = parts.length > 1;
    final decRaw = hasDec ? parts[1].replaceAll(RegExp(r'\D'), '') : '';
    final decPart = hasDec
        ? decRaw.substring(0, decRaw.length.clamp(0, 2))
        : null;

    final digits = intPart.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty && !hasDec) {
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
    final normalized = digits.isEmpty
        ? '0'
        : digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final parsed = int.tryParse(normalized);
    if (parsed == null) return oldValue;
    final formatted = formatRupiahInput(neg ? -parsed : parsed);
    // Tambahkan koma + desimal jika user mengetiknya
    final suffix = hasDec ? ',${decPart ?? ''}' : '';
    final result = '$formatted$suffix';
    return TextEditingValue(
      text: result,
      selection: TextSelection.collapsed(offset: result.length),
    );
  }
}
