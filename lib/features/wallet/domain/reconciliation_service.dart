import 'package:flutter/foundation.dart';

import '../../../shared/models/account.dart';
import '../../../shared/models/transaction.dart';

/// Hasil penghitungan rekonsiliasi saldo ("Cocokkan Saldo").
@immutable
class ReconciliationPlan {
  const ReconciliationPlan({
    required this.accountId,
    required this.recordedBalance,
    required this.actualBalance,
    required this.difference,
    required this.adjustmentType,
  });

  final String accountId;
  final int recordedBalance;
  final int actualBalance;

  /// `actualBalance - recordedBalance`. Positif = saldo nyata lebih besar.
  final int difference;

  /// Tipe transaksi penyesuaian (`income` bila selisih > 0, `expense` bila < 0, `null` bila 0).
  final TxType? adjustmentType;

  bool get isMatched => difference == 0;
  int get absoluteDifference => difference.abs();
}

/// Layanan murni untuk menghitung selisih rekonsiliasi dan membuat transaksi penyesuaian.
abstract final class ReconciliationService {
  static ReconciliationPlan compute({
    required Account account,
    required int actualBalance,
  }) {
    final diff = actualBalance - account.balance;
    return ReconciliationPlan(
      accountId: account.id,
      recordedBalance: account.balance,
      actualBalance: actualBalance,
      difference: diff,
      adjustmentType: diff == 0
          ? null
          : (diff > 0 ? TxType.income : TxType.expense),
    );
  }

  /// Buat transaksi penyesuaian bila selisih != 0. Mengembalikan `null` jika sudah cocok.
  static TransactionRecord? buildAdjustmentTransaction({
    required Account account,
    required ReconciliationPlan plan,
    required String id,
    required DateTime now,
    String? note,
  }) {
    if (plan.isMatched || plan.adjustmentType == null) return null;
    return TransactionRecord(
      id: id,
      accountId: account.id,
      type: plan.adjustmentType!,
      amount: plan.absoluteDifference,
      currency: account.currency,
      categoryId: 'other',
      title: 'Penyesuaian Saldo (${account.name})',
      note: note?.trim().isEmpty ?? true ? null : note!.trim(),
      date: now,
    );
  }
}
