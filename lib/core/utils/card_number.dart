import 'package:flutter/services.dart';

final _nonDigit = RegExp(r'\D');

/// Tampilan kartu: hanya 4 digit terakhir (`•••• 4764`). Nomor lengkap tidak
/// pernah disimpan maupun ditampilkan; nilai lama yang tersimpan lengkap
/// ikut diringkas saat ditampilkan.
String maskCardNumber(String? raw) {
  final digits = (raw ?? '').replaceAll(_nonDigit, '');
  if (digits.length < 4) return '';
  return '•••• ${digits.substring(digits.length - 4)}';
}

/// `0731` / `07/31` → `07/31`; selain itu dikembalikan apa adanya.
String formatExpiry(String? raw) {
  final digits = (raw ?? '').replaceAll(_nonDigit, '');
  if (digits.length != 4) return raw ?? '';
  return '${digits.substring(0, 2)}/${digits.substring(2)}';
}

/// Kedaluwarsa valid: `MM/YY` dengan bulan 01–12.
bool isValidExpiry(String text) =>
    RegExp(r'^(0[1-9]|1[0-2])/\d{2}$').hasMatch(text);

/// Hanya angka, dikelompokkan per 4 digit dengan spasi (maks. 19 digit).
class CardNumberFormatter extends TextInputFormatter {
  const CardNumberFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(_nonDigit, '');
    final capped = digits.length > 19 ? digits.substring(0, 19) : digits;
    final buf = StringBuffer();
    for (var i = 0; i < capped.length; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(capped[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Hanya angka, maksimal 4 digit (untuk input 4 digit terakhir kartu).
class Last4CardDigitsFormatter extends TextInputFormatter {
  const Last4CardDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(_nonDigit, '');
    final capped = digits.length > 4 ? digits.substring(0, 4) : digits;
    return TextEditingValue(
      text: capped,
      selection: TextSelection.collapsed(offset: capped.length),
    );
  }
}

/// Hanya angka, otomatis menyisipkan `/` menjadi `MM/YY`.
class ExpiryFormatter extends TextInputFormatter {
  const ExpiryFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(_nonDigit, '');
    if (digits.length > 4) digits = digits.substring(0, 4);
    final text = digits.length > 2
        ? '${digits.substring(0, 2)}/${digits.substring(2)}'
        : digits;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
