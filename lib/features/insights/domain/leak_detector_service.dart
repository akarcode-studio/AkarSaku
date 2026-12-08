import 'package:flutter/foundation.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../shared/data/default_categories.dart';
import '../../../shared/models/category.dart';
import '../../../shared/models/transaction.dart';

/// Temuan Latte Factor (pengeluaran kecil namun sering).
@immutable
class LatteFactorFinding {
  const LatteFactorFinding({
    required this.categoryId,
    required this.count,
    required this.monthlyTotal,
    required this.yearlyProjection,
  });

  final String categoryId;
  final int count;
  final int monthlyTotal;
  final int yearlyProjection;
}

/// Temuan kenaikan harga langganan / transaksi rutin berulang.
@immutable
class SubscriptionHikeFinding {
  const SubscriptionHikeFinding({
    required this.title,
    required this.previousAmount,
    required this.latestAmount,
    required this.increaseAmount,
  });

  final String title;
  final int previousAmount;
  final int latestAmount;
  final int increaseAmount;
}

/// Temuan pola belanja larut malam (22:00–04:00) atau mood impulsif.
@immutable
class LateNightMoodFinding {
  const LateNightMoodFinding({
    required this.count,
    required this.totalAmount,
    required this.lateNightCount,
    required this.impulsiveMoodCount,
  });

  final int count;
  final int totalAmount;
  final int lateNightCount;
  final int impulsiveMoodCount;
}

/// Proyeksi Slider Skenario Pemangkasan pengeluaran non-esensial.
@immutable
class CutScenario {
  const CutScenario({
    required this.cutPercent,
    required this.discretionaryMonthly,
    required this.monthlySaved,
    required this.yearlySaved,
    required this.dailyAllowanceBoost,
  });

  final int cutPercent;
  final int discretionaryMonthly;
  final int monthlySaved;
  final int yearlySaved;
  final int dailyAllowanceBoost;
}

@immutable
class LeakAuditReport {
  const LeakAuditReport({
    required this.latteFactors,
    required this.subscriptionHikes,
    required this.lateNightMood,
    required this.discretionaryMonthly,
  });

  final List<LatteFactorFinding> latteFactors;
  final List<SubscriptionHikeFinding> subscriptionHikes;
  final LateNightMoodFinding lateNightMood;
  final int discretionaryMonthly;

  CutScenario simulateCut(int cutPercent) {
    final pct = cutPercent.clamp(0, 50);
    final saved = (discretionaryMonthly * pct) ~/ 100;
    return CutScenario(
      cutPercent: pct,
      discretionaryMonthly: discretionaryMonthly,
      monthlySaved: saved,
      yearlySaved: saved * 12,
      dailyAllowanceBoost: saved ~/ 30,
    );
  }
}

/// Detektor kebocoran pengeluaran berbasis data transaksi nyata user (TASK 5.2).
abstract final class LeakDetectorService {
  static const latteMaxSingleAmount = 75000;
  static const latteMinFrequency = 3;
  static const impulsiveMoods = {'stress', 'bored', 'impulsive', 'tired'};

  static LeakAuditReport analyze({
    required List<TransactionRecord> transactions,
    required DateTime now,
  }) {
    final since30 = DateHelpers.dateOnly(now)
        .subtract(const Duration(days: 30));
    final recentExpenses = transactions
        .where(
          (tx) =>
              tx.type == TxType.expense &&
              !DateHelpers.dateOnly(tx.date).isBefore(since30),
        )
        .toList();

    // 1. Latte Factor (transaksi kecil <= Rp 75rb di kategori Keinginan, >= 3x / 30 hari).
    final latteCounts = <String, int>{};
    final latteSums = <String, int>{};
    var discretionaryTotal = 0;

    for (final tx in recentExpenses) {
      final cat = categoryById(tx.categoryId);
      if (cat.group == SpendingGroup.wants) {
        discretionaryTotal += tx.amount;
        if (tx.amount <= latteMaxSingleAmount) {
          latteCounts[tx.categoryId] = (latteCounts[tx.categoryId] ?? 0) + 1;
          latteSums[tx.categoryId] =
              (latteSums[tx.categoryId] ?? 0) + tx.amount;
        }
      }
    }

    final latteFindings = [
      for (final e in latteCounts.entries)
        if (e.value >= latteMinFrequency)
          LatteFactorFinding(
            categoryId: e.key,
            count: e.value,
            monthlyTotal: latteSums[e.key]!,
            yearlyProjection: latteSums[e.key]! * 12,
          ),
    ]..sort((a, b) => b.monthlyTotal.compareTo(a.monthlyTotal));

    // 2. Kenaikan langganan (judul sama muncul di >= 2 bulan berbeda & nominal naik).
    final byTitle = <String, List<TransactionRecord>>{};
    for (final tx in transactions.where((t) => t.type == TxType.expense)) {
      final key = tx.title.trim().toLowerCase();
      if (key.isEmpty) continue;
      (byTitle[key] ??= []).add(tx);
    }
    final hikes = <SubscriptionHikeFinding>[];
    for (final list in byTitle.values) {
      if (list.length < 2) continue;
      list.sort((a, b) => a.date.compareTo(b.date));
      final prev = list[list.length - 2];
      final latest = list.last;
      final diffDays = DateHelpers.daysBetween(prev.date, latest.date);
      if (diffDays >= 20 && latest.amount > prev.amount) {
        hikes.add(
          SubscriptionHikeFinding(
            title: latest.title,
            previousAmount: prev.amount,
            latestAmount: latest.amount,
            increaseAmount: latest.amount - prev.amount,
          ),
        );
      }
    }
    hikes.sort((a, b) => b.increaseAmount.compareTo(a.increaseAmount));

    // 3. Pola larut malam (22:00–04:00) / mood impulsif.
    var lateCount = 0;
    var moodCount = 0;
    var flaggedCount = 0;
    var flaggedTotal = 0;
    for (final tx in recentExpenses) {
      final isLate = tx.date.hour >= 22 || tx.date.hour < 4;
      final isImpulsiveMood =
          tx.mood != null && impulsiveMoods.contains(tx.mood!.toLowerCase());
      if (isLate) lateCount++;
      if (isImpulsiveMood) moodCount++;
      if (isLate || isImpulsiveMood) {
        flaggedCount++;
        flaggedTotal += tx.amount;
      }
    }

    return LeakAuditReport(
      latteFactors: latteFindings,
      subscriptionHikes: hikes,
      lateNightMood: LateNightMoodFinding(
        count: flaggedCount,
        totalAmount: flaggedTotal,
        lateNightCount: lateCount,
        impulsiveMoodCount: moodCount,
      ),
      discretionaryMonthly: discretionaryTotal,
    );
  }
}
