import 'package:akarsaku/core/utils/currency_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrencyFormatter.format', () {
    test('IDR dengan pemisah ribuan titik', () {
      expect(CurrencyFormatter.format(0), 'Rp 0');
      expect(CurrencyFormatter.format(999), 'Rp 999');
      expect(CurrencyFormatter.format(1000), 'Rp 1.000');
      expect(CurrencyFormatter.format(125000), 'Rp 125.000');
      expect(CurrencyFormatter.format(9999999999), 'Rp 9.999.999.999');
    });

    test('negatif & signed', () {
      expect(CurrencyFormatter.format(-125000), '-Rp 125.000');
      expect(CurrencyFormatter.format(125000, signed: true), '+Rp 125.000');
      expect(CurrencyFormatter.format(0, signed: true), 'Rp 0');
    });

    test('mata uang dengan minor unit', () {
      expect(CurrencyFormatter.format(1050, currency: 'USD'), r'US$ 10,50');
      expect(
        CurrencyFormatter.format(123456789, currency: 'SGD'),
        r'S$ 1.234.567,89',
      );
      expect(CurrencyFormatter.format(5, currency: 'EUR'), '€ 0,05');
      expect(CurrencyFormatter.format(1500, currency: 'JPY'), '¥ 1.500');
    });
  });

  test('compact', () {
    expect(CurrencyFormatter.compact(950), 'Rp 950');
    expect(CurrencyFormatter.compact(350000), 'Rp 350 rb');
    expect(CurrencyFormatter.compact(1200000), 'Rp 1,2 jt');
    expect(CurrencyFormatter.compact(2500000000), 'Rp 2,5 M');
    expect(CurrencyFormatter.compact(-1500000), '-Rp 1,5 jt');
  });

  test('masked', () => expect(CurrencyFormatter.masked, 'Rp ••••••'));
}
