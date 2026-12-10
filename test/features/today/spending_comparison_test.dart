import 'package:akarsaku/shared/data/finance_state.dart';
import 'package:akarsaku/shared/models/transaction.dart';
import 'package:akarsaku/shared/providers/finance_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

TransactionRecord _tx(String id, DateTime d, int amount, [TxType? type]) =>
    TransactionRecord(
      id: id,
      accountId: 'a',
      type: type ?? TxType.expense,
      amount: amount,
      currency: 'IDR',
      categoryId: 'food',
      title: id,
      date: d,
    );

SpendingComparison _compute(DateTime now, List<TransactionRecord> txs) {
  final c = ProviderContainer(
    overrides: [
      clockProvider.overrideWithValue(() => now),
      localSeedProvider.overrideWithValue(
        FinanceState.empty().copyWith(transactions: txs),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c.read(spendingComparisonProvider);
}

void main() {
  test('hari ini vs rata-rata bulan lalu (lintas tahun, abaikan income)', () {
    final now = DateTime(2026, 1, 10, 12);
    final r = _compute(now, [
      _tx('today', DateTime(2026, 1, 10, 8), 50000),
      _tx('lm1', DateTime(2025, 12, 1), 310000),
      _tx('lm2', DateTime(2025, 12, 31, 23), 310000),
      _tx('income', DateTime(2025, 12, 5), 9000000, TxType.income),
      _tx('older', DateTime(2025, 11, 30), 999999),
    ]);
    expect(r.todayTotal, 50000);
    expect(r.lastMonthDailyAvg, 20000); // 620000 / 31
    expect(r.deltaPct, 150);
  });

  test('tanpa data bulan lalu → deltaPct null', () {
    final r = _compute(DateTime(2026, 1, 10), [
      _tx('today', DateTime(2026, 1, 10), 50000),
    ]);
    expect(r.deltaPct, isNull);
  });
}
