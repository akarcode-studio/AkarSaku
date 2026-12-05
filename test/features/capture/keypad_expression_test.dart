import 'package:akarsaku/features/capture/domain/keypad_expression.dart';
import 'package:flutter_test/flutter_test.dart';

KeypadExpression type(String keys) {
  var e = const KeypadExpression();
  final re = RegExp(r'000|\d|[+\-]|<');
  for (final m in re.allMatches(keys)) {
    final k = m.group(0)!;
    e = switch (k) {
      '+' || '-' => e.pressOperator(k),
      '<' => e.backspace(),
      _ => e.pressDigit(k),
    };
  }
  return e;
}

void main() {
  test('angka & 000', () {
    expect(type('25000').value, 25000);
    expect(
      type(
        '25'
        '000',
      ).value,
      25000,
    );
    expect(
      type(
        '1'
        '000'
        '000',
      ).value,
      1000000,
    );
  });

  test('tidak ada nol di depan', () {
    expect(type('0').raw, '');
    expect(type('000').raw, '');
    expect(type('5+0').raw, '5+');
    expect(type('5+05').raw, '5+5');
  });

  test('penjumlahan & pengurangan kiri ke kanan', () {
    expect(type('25000+12000-3000').value, 34000);
    expect(type('100-30-20').value, 50);
  });

  test('operator berturut diganti, operator di awal diabaikan', () {
    expect(type('+5').raw, '5');
    expect(type('5+-3').raw, '5-3');
    expect(type('5+').value, 5);
  });

  test('backspace & validitas', () {
    expect(type('123<').value, 12);
    expect(type('5-10').isValidAmount, isFalse);
    expect(type('').isValidAmount, isFalse);
    expect(type('1').isValidAmount, isTrue);
  });

  test('batas digit per term', () {
    expect(
      type(
        '9999999999999'
        '9',
      ).raw.length,
      13,
    );
  });

  test('display dengan pemisah', () {
    expect(type('25000+12000').display, '25.000 + 12.000');
    expect(type('1000-').display, '1.000 − ');
    expect(const KeypadExpression().display, '0');
  });
}
