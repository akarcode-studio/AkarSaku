import 'package:akarsaku/features/today/domain/best_card_recommender.dart';
import 'package:akarsaku/shared/models/account.dart';
import 'package:flutter_test/flutter_test.dart';

Account card(String id, CreditCardMeta m, {int balance = 0}) => Account(
  id: id,
  name: id,
  type: AccountType.creditCard,
  balance: balance,
  ccMeta: m,
);

void main() {
  final today = DateTime(2026, 12, 3); // Kamis

  group('dueDateForPurchase', () {
    test('cetak tgl 17, jatuh tempo tgl 2 bulan berikutnya', () {
      const m = CreditCardMeta(billingDate: 17, dueDate: 2);
      expect(
        BestCardRecommender.dueDateForPurchase(today, m),
        DateTime(2027, 1, 2),
      );
    });
    test('belanja setelah tanggal cetak masuk siklus berikutnya', () {
      const m = CreditCardMeta(billingDate: 1, dueDate: 20);
      expect(
        BestCardRecommender.dueDateForPurchase(today, m),
        DateTime(2027, 1, 20),
      );
    });
  });

  test('reward tertinggi menang; cap penuh → reward 0', () {
    final recs = BestCardRecommender.rank(
      cards: [
        card(
          'cashback',
          const CreditCardMeta(
            billingDate: 17,
            dueDate: 2,
            rewardRatesBps: {'food': 500},
          ),
        ),
        card(
          'capped',
          const CreditCardMeta(
            billingDate: 17,
            dueDate: 2,
            rewardRatesBps: {'food': 1000},
            rewardCapMonthly: 100000,
            rewardEarnedThisMonth: 100000,
          ),
        ),
      ],
      categoryId: 'food',
      amount: 100000,
      today: today,
    );
    expect(recs.first.account.id, 'cashback');
    expect(recs.first.expectedReward, 5000);
    final capped = recs.firstWhere((r) => r.account.id == 'capped');
    expect(capped.capReached, isTrue);
    expect(capped.expectedReward, 0);
  });

  test('reward dibatasi sisa cap', () {
    final recs = BestCardRecommender.rank(
      cards: [
        card(
          'a',
          const CreditCardMeta(
            billingDate: 17,
            dueDate: 2,
            defaultRewardBps: 1000,
            rewardCapMonthly: 10000,
            rewardEarnedThisMonth: 7000,
          ),
        ),
      ],
      categoryId: 'x',
      amount: 100000,
      today: today,
    );
    expect(recs.single.expectedReward, 3000);
  });

  test('reward sama → jatuh tempo terjauh menang, dengan auto-geser libur', () {
    final recs = BestCardRecommender.rank(
      cards: [
        card(
          'near',
          const CreditCardMeta(
            billingDate: 5,
            dueDate: 20,
            defaultRewardBps: 100,
          ),
        ),
        card(
          'far',
          const CreditCardMeta(
            billingDate: 28,
            dueDate: 13,
            defaultRewardBps: 100,
          ),
        ),
      ],
      categoryId: 'x',
      amount: 100000,
      today: today,
    );
    expect(recs.first.account.id, 'far');
    // near: cetak 5 Des → jatuh tempo 20 Des 2026 (Minggu) → 21 Des.
    final near = recs.firstWhere((r) => r.account.id == 'near');
    expect(near.dueDate.effective, DateTime(2026, 12, 21));
    expect(near.dueDate.isShifted, isTrue);
    expect(near.interestFreeDays, 18);
  });

  test('kartu dengan sisa limit tidak cukup dikecualikan', () {
    final recs = BestCardRecommender.rank(
      cards: [
        card(
          'full',
          const CreditCardMeta(
            billingDate: 1,
            dueDate: 15,
            creditLimit: 1000000,
          ),
          balance: -950000,
        ),
      ],
      categoryId: 'x',
      amount: 100000,
      today: today,
    );
    expect(recs, isEmpty);
  });
}
