import 'package:akarsaku/core/state/akarsaku_ui_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

WalletCardModel _card({required int balance, int? limit, bool cc = true}) =>
    WalletCardModel(
      id: 'c',
      name: 'Kartu',
      subtitle: '',
      type: cc ? 'cc' : 'bank',
      maskedNumber: '',
      expiry: '',
      balance: balance,
      completeness: 0,
      gradient: const [Colors.black, Colors.black],
      isCreditCard: cc,
      creditLimit: limit,
    );

void main() {
  test('kartu kredit: sisa limit = limit − tagihan', () {
    final c = _card(balance: -1499367, limit: 20000000);
    expect(c.outstanding, 1499367);
    expect(c.availableLimit, 18500633);
  });

  test('kartu kredit tanpa limit → sisa limit tidak diketahui', () {
    final c = _card(balance: -50000);
    expect(c.availableLimit, isNull);
    expect(c.outstanding, 50000);
  });
}
