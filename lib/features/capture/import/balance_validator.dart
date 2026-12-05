import 'statement_models.dart';

/// Hasil validasi: Saldo Awal + ΣKredit − ΣDebit == Saldo Akhir.
class BalanceCheck {
  const BalanceCheck({
    required this.openingBalance,
    required this.totalCredit,
    required this.totalDebit,
    required this.closingBalance,
  });

  final int openingBalance;
  final int totalCredit;
  final int totalDebit;
  final int closingBalance;

  int get computedClosing => openingBalance + totalCredit - totalDebit;

  /// Selisih (positif = ada kredit yang terlewat / debit berlebih).
  int get difference => closingBalance - computedClosing;

  bool get isBalanced => difference == 0;
}

abstract final class BalanceValidator {
  static BalanceCheck validate(ParsedStatement s) {
    var credit = 0;
    var debit = 0;
    for (final r in s.rows) {
      if (r.isCredit) {
        credit += r.amount;
      } else {
        debit += r.amount;
      }
    }
    return BalanceCheck(
      openingBalance: s.openingBalance,
      totalCredit: credit,
      totalDebit: debit,
      closingBalance: s.closingBalance,
    );
  }
}
