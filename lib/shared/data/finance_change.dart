import 'package:flutter/foundation.dart';

import '../models/account.dart';
import '../models/budget.dart';
import '../models/commitment.dart';
import '../models/goal.dart';
import '../models/transaction.dart';
import '../models/user_profile.dart';

/// Satu perubahan atomik (setara satu WriteBatch Firestore).
@immutable
class FinanceChange {
  const FinanceChange({
    this.upsertAccounts = const [],
    this.deleteAccountIds = const [],
    this.upsertTransactions = const [],
    this.deleteTransactionIds = const [],
    this.upsertCommitments = const [],
    this.deleteCommitmentIds = const [],
    this.upsertBudgets = const [],
    this.deleteBudgetIds = const [],
    this.upsertGoals = const [],
    this.deleteGoalIds = const [],
    this.balanceDeltas = const {},
    this.profile,
  });

  /// Dokumen akun yang ditulis penuh (akun baru / urutan / metadata).
  final List<Account> upsertAccounts;
  final List<String> deleteAccountIds;
  final List<TransactionRecord> upsertTransactions;
  final List<String> deleteTransactionIds;
  final List<Commitment> upsertCommitments;
  final List<String> deleteCommitmentIds;
  final List<Budget> upsertBudgets;
  final List<String> deleteBudgetIds;
  final List<Goal> upsertGoals;
  final List<String> deleteGoalIds;

  /// Perubahan saldo per akun — ditulis sebagai `FieldValue.increment`
  /// agar aman dari race antar perangkat.
  final Map<String, int> balanceDeltas;
  final UserProfile? profile;

  bool get isEmpty =>
      upsertAccounts.isEmpty &&
      deleteAccountIds.isEmpty &&
      upsertTransactions.isEmpty &&
      deleteTransactionIds.isEmpty &&
      upsertCommitments.isEmpty &&
      deleteCommitmentIds.isEmpty &&
      upsertBudgets.isEmpty &&
      deleteBudgetIds.isEmpty &&
      upsertGoals.isEmpty &&
      deleteGoalIds.isEmpty &&
      balanceDeltas.isEmpty &&
      profile == null;
}
