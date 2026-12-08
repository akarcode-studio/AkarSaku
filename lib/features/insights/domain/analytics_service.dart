import 'package:flutter/foundation.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../shared/data/default_categories.dart';
import '../../../shared/models/account.dart';
import '../../../shared/models/category.dart';
import '../../../shared/models/transaction.dart';

@immutable
class MonthlyCashflowPoint {
  const MonthlyCashflowPoint({
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
    required this.estimatedNetWorth,
  });

  final int year;
  final int month;
  final int income;
  final int expense;
  final int estimatedNetWorth;

  String get shortLabel => '${month.toString().padLeft(2, '0')}/${year % 100}';
}

@immutable
class HeatmapDay {
  const HeatmapDay({
    required this.date,
    required this.expense,
    required this.intensity,
  });

  final DateTime date;
  final int expense;

  /// Intensitas 0 (nol) sampai 4 (tertinggi).
  final int intensity;
}

@immutable
class MonthlyAnalytics {
  const MonthlyAnalytics({
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
    required this.byGroup,
    required this.topCategories,
    required this.cashflow6Months,
    required this.heatmap30Days,
    required this.availableMonths,
  });

  final int year;
  final int month;
  final int income;
  final int expense;
  final Map<SpendingGroup, int> byGroup;
  final List<MapEntry<String, int>> topCategories;
  final List<MonthlyCashflowPoint> cashflow6Months;
  final List<HeatmapDay> heatmap30Days;
  final List<(int year, int month)> availableMonths;
}

/// Analitik keuangan bulanan berbasis data transaksi & rekening nyata user (TASK 5.1).
abstract final class AnalyticsService {
  static MonthlyAnalytics compute({
    required List<Account> accounts,
    required List<TransactionRecord> transactions,
    required DateTime anchorNow,
    int? selectedYear,
    int? selectedMonth,
  }) {
    final year = selectedYear ?? anchorNow.year;
    final month = selectedMonth ?? anchorNow.month;

    // Daftar bulan yang tersedia (bulan sekarang + semua bulan yang ada di transaksi).
    final monthSet = <(int, int)>{(anchorNow.year, anchorNow.month)};
    for (final tx in transactions) {
      monthSet.add((tx.date.year, tx.date.month));
    }
    final availableMonths = monthSet.toList()
      ..sort((a, b) {
        final yc = b.$1.compareTo(a.$1);
        return yc != 0 ? yc : b.$2.compareTo(a.$2);
      });

    // Ringkasan bulan terpilih.
    var income = 0;
    final byGroup = <SpendingGroup, int>{};
    final byCat = <String, int>{};
    for (final tx in transactions) {
      if (tx.date.year != year || tx.date.month != month) continue;
      if (tx.type == TxType.income) {
        income += tx.amount;
      } else if (tx.type == TxType.expense) {
        final g = categoryById(tx.categoryId).group;
        byGroup[g] = (byGroup[g] ?? 0) + tx.amount;
        byCat[tx.categoryId] = (byCat[tx.categoryId] ?? 0) + tx.amount;
      }
    }
    final expense = byCat.values.fold<int>(0, (a, b) => a + b);
    final topCats = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Seri 6 bulan terakhir (cashflow & estimasi Net Worth berjalan).
    final currentNetWorth = accounts.fold<int>(0, (s, a) => s + a.balance);
    final months6 = [for (var i = 5; i >= 0; i--) DateTime(year, month - i, 1)];
    final monthlyIncome = <(int, int), int>{};
    final monthlyExpense = <(int, int), int>{};
    for (final tx in transactions) {
      final k = (tx.date.year, tx.date.month);
      if (tx.type == TxType.income) {
        monthlyIncome[k] = (monthlyIncome[k] ?? 0) + tx.amount;
      } else if (tx.type == TxType.expense) {
        monthlyExpense[k] = (monthlyExpense[k] ?? 0) + tx.amount;
      }
    }

    // Rekonstruksi Net Worth mundur dari saldo saat ini.
    final pointsReversed = <MonthlyCashflowPoint>[];
    var runningNw = currentNetWorth;
    for (var i = months6.length - 1; i >= 0; i--) {
      final m = months6[i];
      final k = (m.year, m.month);
      final inc = monthlyIncome[k] ?? 0;
      final exp = monthlyExpense[k] ?? 0;
      pointsReversed.add(
        MonthlyCashflowPoint(
          year: m.year,
          month: m.month,
          income: inc,
          expense: exp,
          estimatedNetWorth: runningNw,
        ),
      );
      runningNw -= (inc - exp);
    }
    final cashflow6Months = pointsReversed.reversed.toList();

    // Heatmap 30 hari terakhir (berakhir pada anchorNow).
    final endDay = DateHelpers.dateOnly(anchorNow);
    final dailyTotals = <DateTime, int>{};
    for (final tx in transactions) {
      if (tx.type != TxType.expense) continue;
      final d = DateHelpers.dateOnly(tx.date);
      final diff = DateHelpers.daysBetween(d, endDay);
      if (diff >= 0 && diff < 30) {
        dailyTotals[d] = (dailyTotals[d] ?? 0) + tx.amount;
      }
    }
    final maxDaily = dailyTotals.values.fold<int>(0, (a, b) => a > b ? a : b);
    final heatmap = <HeatmapDay>[];
    for (var i = 29; i >= 0; i--) {
      final d = DateTime(endDay.year, endDay.month, endDay.day - i);
      final exp = dailyTotals[d] ?? 0;
      final intensity = exp == 0 || maxDaily == 0
          ? 0
          : ((exp * 4 + maxDaily - 1) ~/ maxDaily).clamp(1, 4);
      heatmap.add(HeatmapDay(date: d, expense: exp, intensity: intensity));
    }

    return MonthlyAnalytics(
      year: year,
      month: month,
      income: income,
      expense: expense,
      byGroup: byGroup,
      topCategories: topCats,
      cashflow6Months: cashflow6Months,
      heatmap30Days: heatmap,
      availableMonths: availableMonths,
    );
  }
}
