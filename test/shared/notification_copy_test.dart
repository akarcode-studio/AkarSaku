import 'package:akarsaku/shared/services/notification_copy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tagihan: nominal muncul saat privacy off', () {
    final c = NotificationCopy.billDue(
      billTitle: 'Internet Rumah',
      amount: 425000,
      dueToday: false,
      privacyMode: false,
    );
    expect(c.body, 'Tagihan Internet Rumah Rp 425.000 jatuh tempo besok.');
  });

  test('tagihan: TANPA angka saat privacy on', () {
    final c = NotificationCopy.billDue(
      billTitle: 'Internet Rumah',
      amount: 425000,
      dueToday: true,
      privacyMode: true,
    );
    expect(c.body, 'Tagihan Internet Rumah jatuh tempo hari ini.');
    expect(c.body, isNot(contains('Rp')));
  });

  test('budget: privacy on hanya persentase', () {
    final c = NotificationCopy.budgetAlert(
      categoryName: 'Makan',
      spent: 1700000,
      limit: 2000000,
      privacyMode: true,
    );
    expect(c.title, 'Budget Hampir Habis');
    expect(c.body, 'Budget Makan sudah terpakai 85%.');
    expect(c.body, isNot(contains('Rp')));
    final over = NotificationCopy.budgetAlert(
      categoryName: 'Makan',
      spent: 2100000,
      limit: 2000000,
      privacyMode: false,
    );
    expect(over.title, 'Budget Terlampaui');
    expect(over.body, contains('Rp 2.100.000'));
  });
}
