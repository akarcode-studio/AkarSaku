import 'statement_models.dart';

/// Hasil validasi: Saldo Awal + ΣKredit − ΣDebit == Saldo Akhir.
/// Semua nilai dalam **sen**; gunakan getter `*Rupiah` untuk UI.
class BalanceCheck {
  const BalanceCheck({
    required this.openingCents,
    required this.totalCreditCents,
    required this.totalDebitCents,
    required this.closingCents,
  });

  final int openingCents;
  final int totalCreditCents;
  final int totalDebitCents;
  final int closingCents;

  int get computedClosingCents =>
      openingCents + totalCreditCents - totalDebitCents;

  /// Selisih (positif = ada kredit yang terlewat / debit berlebih).
  int get differenceCents => closingCents - computedClosingCents;

  bool get isBalanced => differenceCents == 0;

  static int _rp(int cents) =>
      cents >= 0 ? (cents + 50) ~/ 100 : -((-cents + 50) ~/ 100);

  int get openingRupiah => _rp(openingCents);
  int get closingRupiah => _rp(closingCents);
  int get differenceRupiah => _rp(differenceCents);
}

abstract final class BalanceValidator {
  static BalanceCheck validate(ParsedStatement s) {
    var credit = 0;
    var debit = 0;
    for (final r in s.rows) {
      if (r.isCredit) {
        credit += r.amountCents;
      } else {
        debit += r.amountCents;
      }
    }
    return BalanceCheck(
      openingCents: s.openingBalanceCents,
      totalCreditCents: credit,
      totalDebitCents: debit,
      closingCents: s.closingBalanceCents,
    );
  }
}
