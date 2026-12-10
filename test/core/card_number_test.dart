import 'package:akarsaku/core/utils/card_number.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

TextEditingValue _type(TextInputFormatter f, String text) =>
    f.formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text));

void main() {
  test('nomor kartu dikelompokkan per 4 digit, hanya angka, maks 19', () {
    const f = CardNumberFormatter();
    expect(_type(f, '4413580900294764').text, '4413 5809 0029 4764');
    expect(_type(f, '44135').text, '4413 5');
    expect(_type(f, '4413-58ab09').text, '4413 5809');
    expect(_type(f, '1' * 25).text.replaceAll(' ', '').length, 19);
  });

  test('tampilan kartu hanya 4 digit terakhir', () {
    expect(maskCardNumber('4413 5809 0029 4764'), '•••• 4764');
    expect(maskCardNumber('4413580900294764'), '•••• 4764');
    expect(maskCardNumber('•••• 4821'), '•••• 4821');
    expect(maskCardNumber('12'), '');
    expect(maskCardNumber(null), '');
  });

  test('expiry otomatis MM/YY dan tervalidasi', () {
    const f = ExpiryFormatter();
    expect(_type(f, '0731').text, '07/31');
    expect(_type(f, '07').text, '07');
    expect(_type(f, '073199').text, '07/31');
    expect(formatExpiry('0731'), '07/31');
    expect(formatExpiry('07/31'), '07/31');
    expect(isValidExpiry('07/31'), isTrue);
    expect(isValidExpiry('13/31'), isFalse);
    expect(isValidExpiry('07/3'), isFalse);
  });
}
