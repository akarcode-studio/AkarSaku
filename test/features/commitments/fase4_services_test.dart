import 'package:akarsaku/features/commitments/domain/budget_evaluator.dart';
import 'package:akarsaku/features/commitments/domain/recurring_commitment_service.dart';
import 'package:akarsaku/features/commitments/domain/savings_impulse_service.dart';
import 'package:akarsaku/shared/models/budget.dart';
import 'package:akarsaku/shared/models/commitment.dart';
import 'package:akarsaku/shared/models/goal.dart';
import 'package:akarsaku/shared/models/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'RecurringCommitmentService mencatat tagihan jatuh tempo & majukan jadwal',
    () {
      final today = DateTime(2026, 12, 8);
      var seq = 0;
      final res = RecurringCommitmentService.processDue(
        commitments: [
          Commitment(
            id: 'c1',
            title: 'Internet Rumah',
            type: CommitmentType.bill,
            amount: 425000,
            frequency: Frequency.monthly,
            nextDueDate: DateTime(2026, 12, 8),
          ),
          Commitment(
            id: 'c2',
            title: 'Cicilan Laptop',
            type: CommitmentType.installment,
            amount: 1000000,
            frequency: Frequency.monthly,
            nextDueDate: DateTime(2026, 12, 5),
            remainingTenor: 1,
          ),
          Commitment(
            id: 'c3',
            title: 'Belum Jatuh Tempo',
            type: CommitmentType.subscription,
            amount: 120000,
            frequency: Frequency.monthly,
            nextDueDate: DateTime(2026, 12, 20),
          ),
        ],
        accountId: 'acc-1',
        today: today,
        idGen: () => 'tx-${seq++}',
      );

      expect(res.generatedTransactions.length, 2);
      expect(res.totalDebit, 1425000);
      // Internet Rumah maju ke 8 Jan 2027 dan tetap belum dibayar siklus depan.
      final c1 = res.updatedCommitments.firstWhere((c) => c.id == 'c1');
      expect(c1.nextDueDate, DateTime(2027, 1, 8));
      expect(c1.isPaidThisCycle, isFalse);
      // Cicilan tenor tersisa 1 → menjadi 0 & lunas.
      final c2 = res.updatedCommitments.firstWhere((c) => c.id == 'c2');
      expect(c2.remainingTenor, 0);
      expect(c2.isPaidThisCycle, isTrue);
    },
  );

  test('BudgetEvaluator mengevaluasi ambang 80% dan 100%', () {
    final today = DateTime(2026, 12, 8);
    const budget = Budget(
      id: 'b1',
      categoryId: 'food',
      limitAmount: 1000000,
      period: BudgetPeriod.monthly,
    );

    final eval80 = BudgetEvaluator.evaluate(
      budget: budget,
      transactions: [
        TransactionRecord(
          id: 't1',
          accountId: 'a1',
          type: TxType.expense,
          amount: 850000,
          currency: 'IDR',
          categoryId: 'food',
          title: 'Makan',
          date: today,
        ),
      ],
      today: today,
    );
    expect(eval80.level, BudgetAlertLevel.warning80);
    expect(eval80.shouldSend80Alert, isTrue);
    expect(eval80.shouldSend100Alert, isFalse);

    final eval100 = BudgetEvaluator.evaluate(
      budget: budget,
      transactions: [
        TransactionRecord(
          id: 't2',
          accountId: 'a1',
          type: TxType.expense,
          amount: 1100000,
          currency: 'IDR',
          categoryId: 'food',
          title: 'Makan',
          date: today,
        ),
      ],
      today: today,
    );
    expect(eval100.level, BudgetAlertLevel.exceeded100);
    expect(eval100.shouldSend100Alert, isTrue);
  });

  test('SavingsImpulseService menghitung Runway, Pay Yourself First, dan Cek Sebelum Beli', () {
    final today = DateTime(2026, 12, 8);
    const goals = [
      Goal(
        id: 'g1',
        title: 'Dana Darurat',
        targetAmount: 30000000,
        currentAmount: 15000000,
        monthlyContribution: 1500000,
        payYourselfFirstPct: 15,
        isEmergencyFund: true,
      ),
    ];
    final txs = [
      TransactionRecord(
        id: 't1',
        accountId: 'a1',
        type: TxType.expense,
        amount: 5000000,
        currency: 'IDR',
        categoryId: 'bills',
        title: 'Tagihan Pokok',
        date: today,
      ),
      TransactionRecord(
        id: 't2',
        accountId: 'a1',
        type: TxType.income,
        amount: 16000000,
        currency: 'IDR',
        categoryId: 'salary',
        title: 'Gaji',
        date: today,
      ),
    ];

    final runway = SavingsImpulseService.computeRunway(
      goals: goals,
      transactions: txs,
      commitments: const [],
      today: today,
    );
    expect(runway.emergencyBalance, 15000000);
    expect(runway.monthlyEssentialCost, 5000000);
    expect(runway.runwayMonths, 3.0);

    final pyf = SavingsImpulseService.payYourselfFirstPlan(
      goals: goals,
      monthlyIncome: 16000000,
    );
    expect(pyf.single.recommendedAmount, 2400000);

    final check = SavingsImpulseService.checkBeforeBuy(
      price: 500000,
      dailyAllowance: 100000,
      monthlyIncome: 16000000,
    );
    expect(check.allowanceDays, 5);
    expect(check.workHours, 5);
    expect(check.recommendWait, isTrue);
  });
}
