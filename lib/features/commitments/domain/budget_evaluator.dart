import 'package:flutter/foundation.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../shared/models/budget.dart';
import '../../../shared/models/transaction.dart';

enum BudgetAlertLevel { safe, warning80, exceeded100 }

/// Hasil evaluasi satu budget terhadap transaksi nyata user.
@immutable
class BudgetEvaluation {
  const BudgetEvaluation({
    required this.budget,
    required this.spent,
    required this.ratio,
    required this.level,
  });

  final Budget budget;
  final int spent;
  final double ratio;
  final BudgetAlertLevel level;

  bool get shouldSend80Alert =>
      level == BudgetAlertLevel.warning80 && !budget.alert80Sent;

  bool get shouldSend100Alert =>
      level == BudgetAlertLevel.exceeded100 && !budget.alert100Sent;
}

/// Evaluasi budget mingguan/bulanan/tahunan (TASK 4.2).
abstract final class BudgetEvaluator {
  static BudgetEvaluation evaluate({
    required Budget budget,
    required List<TransactionRecord> transactions,
    required DateTime today,
  }) {
    final t = DateHelpers.dateOnly(today);
    final spent = transactions
        .where(
          (tx) =>
              tx.type == TxType.expense &&
              tx.categoryId == budget.categoryId &&
              _inPeriod(tx.date, t, budget.period),
        )
        .fold<int>(0, (sum, tx) => sum + tx.amount);

    final ratio = budget.limitAmount <= 0 ? 0.0 : spent / budget.limitAmount;
    final level = ratio >= 1.0
        ? BudgetAlertLevel.exceeded100
        : ratio >= 0.8
        ? BudgetAlertLevel.warning80
        : BudgetAlertLevel.safe;

    return BudgetEvaluation(
      budget: budget,
      spent: spent,
      ratio: ratio,
      level: level,
    );
  }

  static bool _inPeriod(DateTime txDate, DateTime today, BudgetPeriod period) {
    final d = DateHelpers.dateOnly(txDate);
    return switch (period) {
      BudgetPeriod.weekly => () {
        // Senin s/d Minggu pada minggu kalender yang sama.
        final startOfWeek = DateTime(
          today.year,
          today.month,
          today.day - (today.weekday - DateTime.monday),
        );
        final endOfWeek = DateTime(
          startOfWeek.year,
          startOfWeek.month,
          startOfWeek.day + 7,
        );
        return !d.isBefore(startOfWeek) && d.isBefore(endOfWeek);
      }(),
      BudgetPeriod.monthly => d.year == today.year && d.month == today.month,
      BudgetPeriod.yearly => d.year == today.year,
    };
  }
}
