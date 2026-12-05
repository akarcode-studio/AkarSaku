import 'package:akarsaku/features/today/domain/daily_allowance_service.dart';
import 'package:akarsaku/shared/models/account.dart';
import 'package:akarsaku/shared/models/commitment.dart';
import 'package:akarsaku/shared/models/goal.dart';
import 'package:akarsaku/shared/models/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';

Account acc(String id, AccountType t, int bal, {String cur = 'IDR'}) =>
    Account(id: id, name: id, type: t, balance: bal, currency: cur);

void main() {
  final today = DateTime(2026, 12, 5); // gajian 25 → 20 hari
  const profile = UserProfile(displayName: 'x', paydayDate: 25);

  test('rumus dasar penghasilan tetap (r = 10%)', () {
    final a = DailyAllowanceService.compute(
      today: today,
      profile: profile,
      accounts: [
        acc('bca', AccountType.bank, 10000000),
        acc('cash', AccountType.cash, 500000),
      ],
      commitments: const [],
      goals: const [],
    );
    expect(a.daysUntilPayday, 20);
    expect(a.liquidBalance, 10500000);
    // ⌊10.500.000 / 20 × 0,9⌋ = 472.500
    expect(a.amount, 472500);
    expect(a.status, AllowanceStatus.safe);
  });

  test('dikurangi goal, tagihan CC, dan komitmen s/d gajian', () {
    final a = DailyAllowanceService.compute(
      today: today,
      profile: profile.copyWith(incomeType: IncomeType.irregular),
      accounts: [
        acc('bca', AccountType.bank, 10000000),
        acc('cc', AccountType.creditCard, -1500000),
        acc('usd', AccountType.bank, 100000, cur: 'USD'), // diabaikan
      ],
      commitments: [
        Commitment(
          id: 'c1',
          title: 'Internet',
          type: CommitmentType.bill,
          amount: 400000,
          frequency: Frequency.monthly,
          nextDueDate: DateTime(2026, 12, 10),
        ),
        Commitment(
          id: 'c2',
          title: 'Setelah gajian',
          type: CommitmentType.bill,
          amount: 999999,
          frequency: Frequency.monthly,
          nextDueDate: DateTime(2026, 12, 26),
        ),
        Commitment(
          id: 'c3',
          title: 'Mingguan',
          type: CommitmentType.subscription,
          amount: 50000,
          frequency: Frequency.weekly,
          nextDueDate: DateTime(2026, 12, 6),
        ), // 6,13,20
      ],
      goals: const [
        Goal(
          id: 'g',
          title: 'DD',
          targetAmount: 10000000,
          currentAmount: 9500000,
          monthlyContribution: 1000000,
        ),
        Goal(
          id: 'done',
          title: 'Selesai',
          targetAmount: 1,
          currentAmount: 1,
          monthlyContribution: 999,
        ),
      ],
    );
    expect(a.creditCardDue, 1500000);
    expect(a.goalAllocation, 500000); // dijepit sisa target
    expect(a.commitmentsDue, 400000 + 3 * 50000);
    expect(a.freeBalance, 10000000 - 500000 - 1500000 - 550000);
    // r = 20%: ⌊7.450.000 × 0,8 / 20⌋ = 298.000
    expect(a.amount, 298000);
  });

  test('edge case defisit → Rp 0 + nominal minus', () {
    final a = DailyAllowanceService.compute(
      today: today,
      profile: profile,
      accounts: [
        acc('bca', AccountType.bank, 100000),
        acc('cc', AccountType.creditCard, -400000),
      ],
      commitments: const [],
      goals: const [],
    );
    expect(a.amount, 0);
    expect(a.isDeficit, isTrue);
    expect(a.deficitAmount, 300000);
    expect(a.status, AllowanceStatus.deficit);
  });

  test('hari gajian sendiri → hitung sampai gajian bulan depan, pembulatan ke bawah', () {
    final a = DailyAllowanceService.compute(
      today: DateTime(2026, 12, 25),
      profile: profile.copyWith(incomeType: IncomeType.mixed),
      accounts: [acc('bca', AccountType.bank, 1000001)],
      commitments: const [],
      goals: const [],
    );
    expect(a.daysUntilPayday, 31);
    // ⌊1.000.001 × 0,85 / 31⌋ = ⌊27.419,38⌋
    expect(a.amount, 27419);
    expect(a.status, AllowanceStatus.caution);
  });

  test('komitmen yang sudah dibayar siklus ini tidak dihitung', () {
    final a = DailyAllowanceService.compute(
      today: today,
      profile: profile,
      accounts: [acc('bca', AccountType.bank, 2000000)],
      commitments: [
        Commitment(
          id: 'c',
          title: 'x',
          type: CommitmentType.bill,
          amount: 500000,
          frequency: Frequency.monthly,
          nextDueDate: DateTime(2026, 12, 10),
          isPaidThisCycle: true,
        ),
      ],
      goals: const [],
    );
    expect(a.commitmentsDue, 0);
  });
}
