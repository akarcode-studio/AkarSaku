import 'package:flutter/foundation.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../shared/data/default_categories.dart';
import '../../../shared/models/category.dart';
import '../../../shared/models/commitment.dart';
import '../../../shared/models/goal.dart';
import '../../../shared/models/transaction.dart';

/// Ringkasan Runway Dana Darurat (berapa bulan bertahan).
@immutable
class EmergencyRunway {
  const EmergencyRunway({
    required this.emergencyBalance,
    required this.monthlyEssentialCost,
    required this.runwayMonthsTenths,
  });

  final int emergencyBalance;
  final int monthlyEssentialCost;

  /// Jumlah bulan dalam satuan persepuluhan (mis. 45 = 4.5 bulan).
  final int runwayMonthsTenths;

  double get runwayMonths => runwayMonthsTenths / 10.0;
}

/// Rencana alokasi otomatis "Pay Yourself First".
@immutable
class PayYourselfFirstItem {
  const PayYourselfFirstItem({
    required this.goal,
    required this.pct,
    required this.recommendedAmount,
  });

  final Goal goal;
  final int pct;
  final int recommendedAmount;
}

/// Hasil kalkulator "Cek Sebelum Beli" (Rem Belanja).
@immutable
class ImpulseCheckResult {
  const ImpulseCheckResult({
    required this.price,
    required this.allowanceDays,
    required this.workHours,
    required this.recommendWait,
  });

  final int price;
  final int allowanceDays;
  final int workHours;

  /// Disarankan masuk Wishlist Masa Tunggu jika > 2 hari Jatah Harian.
  final bool recommendWait;
}

/// Layanan Tabungan & Rem Belanja (TASK 4.3) memakai data transaksi nyata user.
abstract final class SavingsImpulseService {
  static EmergencyRunway computeRunway({
    required List<Goal> goals,
    required List<TransactionRecord> transactions,
    required List<Commitment> commitments,
    required DateTime today,
  }) {
    final efBalance = goals
        .where((g) => g.isEmergencyFund)
        .fold<int>(0, (s, g) => s + g.currentAmount);

    final since = DateHelpers.dateOnly(today)
        .subtract(const Duration(days: 30));
    final needsSpend = transactions
        .where(
          (tx) =>
              tx.type == TxType.expense &&
              !DateHelpers.dateOnly(tx.date).isBefore(since) &&
              categoryById(tx.categoryId).group == SpendingGroup.needs,
        )
        .fold<int>(0, (s, tx) => s + tx.amount);

    final monthlyCommitments = commitments
        .where((c) => c.frequency == Frequency.monthly)
        .fold<int>(0, (s, c) => s + c.amount);

    final essential = needsSpend > 0 ? needsSpend : monthlyCommitments;
    final tenths = essential <= 0 ? 0 : (efBalance * 10) ~/ essential;

    return EmergencyRunway(
      emergencyBalance: efBalance,
      monthlyEssentialCost: essential,
      runwayMonthsTenths: tenths,
    );
  }

  /// Hitung estimasi pemasukan bulanan nyata (30 hari terakhir).
  static int recentMonthlyIncome(
    List<TransactionRecord> transactions,
    DateTime today,
  ) {
    final since = DateHelpers.dateOnly(today)
        .subtract(const Duration(days: 30));
    return transactions
        .where(
          (tx) =>
              tx.type == TxType.income &&
              !DateHelpers.dateOnly(tx.date).isBefore(since),
        )
        .fold<int>(0, (s, tx) => s + tx.amount);
  }

  /// Hitung saran transfer "Pay Yourself First" untuk setiap goal yang punya persentase.
  static List<PayYourselfFirstItem> payYourselfFirstPlan({
    required List<Goal> goals,
    required int monthlyIncome,
  }) => [
    for (final g in goals)
      if ((g.payYourselfFirstPct ?? 0) > 0)
        PayYourselfFirstItem(
          goal: g,
          pct: g.payYourselfFirstPct!,
          recommendedAmount: (monthlyIncome * g.payYourselfFirstPct!) ~/ 100,
        ),
  ];

  /// Kalkulator "Cek Sebelum Beli": terjemahkan harga ke hari Jatah Harian & jam kerja.
  static ImpulseCheckResult checkBeforeBuy({
    required int price,
    required int dailyAllowance,
    required int monthlyIncome,
  }) {
    if (price <= 0) {
      return const ImpulseCheckResult(
        price: 0,
        allowanceDays: 0,
        workHours: 0,
        recommendWait: false,
      );
    }
    final days = dailyAllowance <= 0
        ? 99
        : (price + dailyAllowance - 1) ~/ dailyAllowance;
    // Asumsi standar 160 jam kerja per bulan.
    final hours = monthlyIncome <= 0
        ? 0
        : (price * 160 + monthlyIncome - 1) ~/ monthlyIncome;
    return ImpulseCheckResult(
      price: price,
      allowanceDays: days,
      workHours: hours,
      recommendWait: days >= 2,
    );
  }
}
