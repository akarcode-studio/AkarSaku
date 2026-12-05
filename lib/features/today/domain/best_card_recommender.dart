import 'package:flutter/foundation.dart';

import '../../../core/constants/holidays.dart';
import '../../../core/utils/date_helpers.dart';
import '../../../shared/models/account.dart';

@immutable
class CardRecommendation {
  const CardRecommendation({
    required this.account,
    required this.score,
    required this.expectedReward,
    required this.rewardBps,
    required this.capReached,
    required this.interestFreeDays,
    required this.dueDate,
  });

  final Account account;

  /// Skor 0–100.
  final int score;

  /// Estimasi reward (Rupiah) untuk nominal belanja yang diberikan.
  final int expectedReward;
  final int rewardBps;
  final bool capReached;

  /// Hari bebas bunga s/d jatuh tempo (setelah auto-geser libur).
  final int interestFreeDays;
  final ShiftedDueDate dueDate;
}

/// Rekomendasi Kartu Terbaik (SPEC.md §1.3). Skor = 60% reward
/// (dinormalisasi, 0 jika cap penuh) + 40% jarak jatuh tempo.
abstract final class BestCardRecommender {
  static const int rewardWeight = 60;
  static const int graceWeight = 40;

  /// Hitung tanggal jatuh tempo untuk belanja yang dilakukan [today].
  /// Belanja masuk ke tagihan pada tanggal cetak berikutnya (≥ hari ini),
  /// lalu jatuh tempo pada [CreditCardMeta.dueDate] setelah tanggal cetak.
  static DateTime dueDateForPurchase(DateTime today, CreditCardMeta m) {
    final t = DateHelpers.dateOnly(today);
    var billing = DateHelpers.clampedDate(t.year, t.month, m.billingDate);
    if (billing.isBefore(t)) {
      billing = DateHelpers.clampedDate(t.year, t.month + 1, m.billingDate);
    }
    final dueMonth = m.dueDate > m.billingDate
        ? billing.month
        : billing.month + 1;
    return DateHelpers.clampedDate(billing.year, dueMonth, m.dueDate);
  }

  static List<CardRecommendation> rank({
    required List<Account> cards,
    required String categoryId,
    required int amount,
    required DateTime today,
  }) {
    final eligible = cards.where((a) {
      final m = a.ccMeta;
      if (a.type != AccountType.creditCard || m == null) return false;
      if (m.creditLimit > 0 && m.creditLimit + a.balance < amount) return false;
      return true;
    }).toList();
    if (eligible.isEmpty) return const [];

    final raw = <(Account, int, int, bool, int, ShiftedDueDate)>[];
    for (final a in eligible) {
      final m = a.ccMeta!;
      final bps = m.rewardBpsFor(categoryId);
      var reward = amount * bps ~/ 10000;
      final remaining = m.remainingRewardCap;
      final capReached = remaining != null && remaining <= 0;
      if (remaining != null && reward > remaining) reward = remaining;
      final due = shiftDueDateToWorkingDay(dueDateForPurchase(today, m));
      final days = DateHelpers.daysBetween(today, due.effective);
      raw.add((a, bps, reward, capReached, days, due));
    }

    final maxReward = raw.fold<int>(0, (s, r) => r.$3 > s ? r.$3 : s);
    final maxDays = raw.fold<int>(0, (s, r) => r.$5 > s ? r.$5 : s);

    final out =
        [
          for (final r in raw)
            CardRecommendation(
              account: r.$1,
              rewardBps: r.$2,
              expectedReward: r.$3,
              capReached: r.$4,
              interestFreeDays: r.$5,
              dueDate: r.$6,
              score:
                  (maxReward == 0 ? 0 : r.$3 * rewardWeight ~/ maxReward) +
                  (maxDays == 0 ? 0 : r.$5 * graceWeight ~/ maxDays),
            ),
        ]..sort((a, b) {
          final c = b.score.compareTo(a.score);
          return c != 0 ? c : b.interestFreeDays.compareTo(a.interestFreeDays);
        });
    return out;
  }
}
