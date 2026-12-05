import 'package:flutter/foundation.dart';

import '../models/account.dart';
import '../models/commitment.dart';
import '../models/transaction.dart';
import '../models/user_profile.dart';

/// Satu perubahan atomik (setara satu WriteBatch Firestore).
@immutable
class FinanceChange {
  const FinanceChange({
    this.upsertAccounts = const [],
    this.upsertTransactions = const [],
    this.upsertCommitments = const [],
    this.balanceDeltas = const {},
    this.profile,
  });

  /// Dokumen akun yang ditulis penuh (akun baru / urutan / metadata).
  final List<Account> upsertAccounts;
  final List<TransactionRecord> upsertTransactions;
  final List<Commitment> upsertCommitments;

  /// Perubahan saldo per akun — ditulis sebagai `FieldValue.increment`
  /// agar aman dari race antar perangkat.
  final Map<String, int> balanceDeltas;
  final UserProfile? profile;

  bool get isEmpty =>
      upsertAccounts.isEmpty &&
      upsertTransactions.isEmpty &&
      upsertCommitments.isEmpty &&
      balanceDeltas.isEmpty &&
      profile == null;
}
