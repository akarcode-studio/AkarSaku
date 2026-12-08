import 'package:flutter/foundation.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../shared/models/commitment.dart';
import '../../../shared/models/transaction.dart';

/// Hasil pemrosesan transaksi berulang otomatis untuk tagihan jatuh tempo.
@immutable
class RecurringProcessResult {
  const RecurringProcessResult({
    required this.updatedCommitments,
    required this.generatedTransactions,
    required this.totalDebit,
  });

  final List<Commitment> updatedCommitments;
  final List<TransactionRecord> generatedTransactions;
  final int totalDebit;

  bool get hasChanges => generatedTransactions.isNotEmpty;
}

/// Layanan transaksi berulang otomatis (TASK 4.1).
abstract final class RecurringCommitmentService {
  /// Daftar komitmen yang sudah jatuh tempo (<= [today]) dan belum dibayar.
  static List<Commitment> dueCommitments(
    List<Commitment> commitments,
    DateTime today,
  ) {
    final t = DateHelpers.dateOnly(today);
    return [
      for (final c in commitments)
        if (!c.isPaidThisCycle &&
            (c.remainingTenor == null || c.remainingTenor! > 0) &&
            !DateHelpers.dateOnly(c.nextDueDate).isAfter(t))
          c,
    ];
  }

  /// Catat semua komitmen jatuh tempo menjadi transaksi pengeluaran nyata
  /// dan majukan jadwal ke siklus berikutnya.
  static RecurringProcessResult processDue({
    required List<Commitment> commitments,
    required String accountId,
    required DateTime today,
    required String Function() idGen,
  }) {
    final due = dueCommitments(commitments, today);
    if (due.isEmpty) {
      return const RecurringProcessResult(
        updatedCommitments: [],
        generatedTransactions: [],
        totalDebit: 0,
      );
    }

    final updated = <Commitment>[];
    final txs = <TransactionRecord>[];
    var total = 0;

    for (final c in due) {
      txs.add(
        TransactionRecord(
          id: idGen(),
          accountId: accountId,
          type: TxType.expense,
          amount: c.amount,
          currency: 'IDR',
          categoryId: 'bills',
          title: '${c.title} (Otomatis)',
          date: today,
        ),
      );
      total += c.amount;

      final nextTenor = c.remainingTenor == null ? null : c.remainingTenor! - 1;
      final nextDate = _advanceDate(c.nextDueDate, c.frequency);
      if (nextDate == null || (nextTenor != null && nextTenor <= 0)) {
        updated.add(
          c.copyWith(isPaidThisCycle: true, remainingTenor: nextTenor),
        );
      } else {
        updated.add(
          c.copyWith(
            nextDueDate: nextDate,
            isPaidThisCycle: false,
            remainingTenor: nextTenor,
          ),
        );
      }
    }

    return RecurringProcessResult(
      updatedCommitments: updated,
      generatedTransactions: txs,
      totalDebit: total,
    );
  }

  static DateTime? _advanceDate(DateTime d, Frequency f) => switch (f) {
    Frequency.daily => DateTime(d.year, d.month, d.day + 1),
    Frequency.weekly => DateTime(d.year, d.month, d.day + 7),
    Frequency.monthly => DateHelpers.clampedDate(d.year, d.month + 1, d.day),
    Frequency.yearly => DateHelpers.clampedDate(d.year + 1, d.month, d.day),
    Frequency.once => null,
  };
}
