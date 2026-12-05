import 'package:flutter/foundation.dart';

import '../models/account.dart';
import '../models/budget.dart';
import '../models/commitment.dart';
import '../models/goal.dart';
import '../models/transaction.dart';
import '../models/user_profile.dart';

/// Snapshot seluruh data keuangan user yang sedang login.
@immutable
class FinanceState {
  const FinanceState({
    required this.profile,
    required this.accounts,
    required this.transactions,
    required this.commitments,
    required this.goals,
    required this.budgets,
  });

  final UserProfile profile;
  final List<Account> accounts;
  final List<TransactionRecord> transactions;
  final List<Commitment> commitments;
  final List<Goal> goals;
  final List<Budget> budgets;

  List<Account> get sortedAccounts =>
      [...accounts]..sort((a, b) => a.order.compareTo(b.order));

  List<Account> get creditCards =>
      sortedAccounts.where((a) => a.type == AccountType.creditCard).toList();

  List<TransactionRecord> get recentTransactions =>
      [...transactions]..sort((a, b) => b.date.compareTo(a.date));

  Account? accountById(String id) {
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  FinanceState copyWith({
    UserProfile? profile,
    List<Account>? accounts,
    List<TransactionRecord>? transactions,
    List<Commitment>? commitments,
    List<Goal>? goals,
    List<Budget>? budgets,
  }) =>
      FinanceState(
        profile: profile ?? this.profile,
        accounts: accounts ?? this.accounts,
        transactions: transactions ?? this.transactions,
        commitments: commitments ?? this.commitments,
        goals: goals ?? this.goals,
        budgets: budgets ?? this.budgets,
      );
}
