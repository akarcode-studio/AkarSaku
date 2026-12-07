import 'package:akarsaku/features/wallet/domain/reconciliation_service.dart';
import 'package:akarsaku/shared/models/account.dart';
import 'package:akarsaku/shared/models/transaction.dart';
import 'package:akarsaku/shared/providers/finance_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/demo_seed.dart';

void main() {
  const bca = Account(
    id: 'acc-bca',
    name: 'BCA',
    type: AccountType.bank,
    balance: 5000000,
    completenessPct: 60,
  );

  test('ReconciliationService menghitung selisih cocok, lebih, dan kurang', () {
    final matched = ReconciliationService.compute(
      account: bca,
      actualBalance: 5000000,
    );
    expect(matched.isMatched, isTrue);
    expect(matched.adjustmentType, isNull);
    expect(
      ReconciliationService.buildAdjustmentTransaction(
        account: bca,
        plan: matched,
        id: 'tx-1',
        now: DateTime(2026, 12, 6),
      ),
      isNull,
    );

    final surplus = ReconciliationService.compute(
      account: bca,
      actualBalance: 5150000,
    );
    expect(surplus.difference, 150000);
    expect(surplus.adjustmentType, TxType.income);

    final deficit = ReconciliationService.compute(
      account: bca,
      actualBalance: 4800000,
    );
    expect(deficit.difference, -200000);
    expect(deficit.adjustmentType, TxType.expense);
    final tx = ReconciliationService.buildAdjustmentTransaction(
      account: bca,
      plan: deficit,
      id: 'tx-2',
      now: DateTime(2026, 12, 6),
    );
    expect(tx, isNotNull);
    expect(tx!.amount, 200000);
    expect(tx.type, TxType.expense);
  });

  test('FinanceNotifier.reconcileAccount memperbarui saldo, skor 100%, dan transaksi', () {
    final now = DateTime(2026, 12, 6, 10, 0);
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        localSeedProvider.overrideWithValue(demoSeed(now)),
      ],
    );
    addTearDown(container.dispose);

    final before = container.read(financeProvider);
    final target = before.sortedAccounts.first;
    final txCountBefore = before.transactions.length;

    container
        .read(financeProvider.notifier)
        .reconcileAccount(
          accountId: target.id,
          actualBalance: target.balance - 50000,
          createAdjustmentTx: true,
        );

    final after = container.read(financeProvider);
    final updated = after.accountById(target.id)!;
    expect(updated.balance, target.balance - 50000);
    expect(updated.completenessPct, 100);
    expect(updated.lastReconciledAt, now);
    expect(after.transactions.length, txCountBefore + 1);
    expect(after.transactions.last.amount, 50000);
    expect(after.transactions.last.type, TxType.expense);
  });
}
