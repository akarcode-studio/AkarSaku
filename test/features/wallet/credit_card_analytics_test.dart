import 'package:akarsaku/features/wallet/domain/credit_card_analytics.dart';
import 'package:akarsaku/shared/models/account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Jatuh tempo di Hari Natal 2026 otomatis digeser ke Senin 28 Des 2026',
    () {
      const meta = CreditCardMeta(billingDate: 10, dueDate: 25);
      final shifted = CreditCardAnalytics.nextShiftedDueDate(
        meta,
        DateTime(2026, 12, 10),
      );
      expect(shifted.original, DateTime(2026, 12, 25));
      expect(shifted.effective, DateTime(2026, 12, 28));
      expect(shifted.isShifted, isTrue);
      expect(shifted.label, '(Auto-Geser)');
      expect(
        CreditCardAnalytics.shiftReasonFor(shifted.original),
        'Kelahiran Yesus Kristus',
      );
    },
  );

  test('Simulasi bunga bayar minimum menghitung bunga & tenor dengan integer murni', () {
    final zero = CreditCardAnalytics.simulateMinimumPayment(
      debtAmount: 0,
      monthlyInterestBps: 175,
    );
    expect(zero.totalMinimumInterest, 0);
    expect(zero.monthsToPayoff, 0);

    final sim = CreditCardAnalytics.simulateMinimumPayment(
      debtAmount: 5000000,
      monthlyInterestBps: 175, // 1.75% per bulan
    );
    expect(sim.minimumPaymentAmount, 250000); // 5% dari 5jt
    expect(sim.firstMonthInterest, 87500); // 1.75% dari 5jt
    expect(sim.totalMinimumInterest, greaterThan(sim.firstMonthInterest));
    expect(sim.monthsToPayoff, greaterThan(12));
    expect(sim.cappedAtMaxMonths, isFalse);
  });

  test('CreditCardAnalytics.summarize memeriksa Mode Utang Longgar & pemakaian limit', () {
    const cc = Account(
      id: 'cc-1',
      name: 'BCA Everyday',
      type: AccountType.creditCard,
      balance: -2500000,
      ccMeta: CreditCardMeta(
        billingDate: 10,
        dueDate: 25,
        creditLimit: 10000000,
        rewardCapMonthly: 100000,
        rewardEarnedThisMonth: 40000,
        consecutiveFullPaidCycles: 2,
        isLooseDebtMode: true,
      ),
    );

    final summary = CreditCardAnalytics.summarize(cc, DateTime(2026, 12, 10));
    expect(summary.debtAmount, 2500000);
    expect(summary.utilizationPct, 25);
    expect(summary.meta.remainingRewardCap, 60000);
    expect(summary.looseDebtEligible, isTrue);
    expect(summary.looseDebtActive, isTrue);
    expect(summary.dueDate.isShifted, isTrue);
  });
}
