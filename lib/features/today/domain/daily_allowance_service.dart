import 'package:flutter/foundation.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../shared/models/account.dart';
import '../../../shared/models/commitment.dart';
import '../../../shared/models/goal.dart';
import '../../../shared/models/user_profile.dart';

enum AllowanceStatus { safe, caution, deficit }

@immutable
class DailyAllowance {
  const DailyAllowance({
    required this.amount,
    required this.freeBalance,
    required this.liquidBalance,
    required this.goalAllocation,
    required this.creditCardDue,
    required this.commitmentsDue,
    required this.daysUntilPayday,
    required this.reserveBps,
    required this.nextPayday,
  });

  /// Jatah Harian (Rupiah, dibulatkan ke bawah).
  final int amount;

  /// Saldo Bebas (boleh negatif = defisit).
  final int freeBalance;
  final int liquidBalance;
  final int goalAllocation;
  final int creditCardDue;
  final int commitmentsDue;
  final int daysUntilPayday;
  final int reserveBps;
  final DateTime nextPayday;

  bool get isDeficit => freeBalance <= 0;

  /// Nominal minus untuk subteks status defisit.
  int get deficitAmount => isDeficit ? -freeBalance : 0;

  /// Cadangan total yang ditahan s/d gajian.
  int get reserveTotal => isDeficit ? 0 : freeBalance * reserveBps ~/ 10000;

  AllowanceStatus get status {
    if (isDeficit) return AllowanceStatus.deficit;
    // Waspada bila jatah harian < 50.000 (heuristik awal, bisa dikonfigurasi).
    if (amount < 50000) return AllowanceStatus.caution;
    return AllowanceStatus.safe;
  }
}

/// Jatah Harian (SPEC.md §1.1):
///
/// Saldo Bebas = Saldo Likuid − Alokasi Goal − Tagihan CC Berjalan
///               − Tagihan & Cicilan s/d Gajian
/// Jatah = ⌊ max(0, Saldo Bebas) / max(1, Sisa Hari) × (1 − r) ⌋
///
/// Semua aritmetika `int` (r dalam basis point) → tanpa floating drift.
abstract final class DailyAllowanceService {
  static DailyAllowance compute({
    required DateTime today,
    required UserProfile profile,
    required List<Account> accounts,
    required List<Commitment> commitments,
    required List<Goal> goals,
  }) {
    final t = DateHelpers.dateOnly(today);
    final payday = DateHelpers.nextPayday(t, profile.paydayDate);
    final days = DateHelpers.daysUntilPayday(t, profile.paydayDate);

    // Hanya akun IDR yang dihitung; konversi multi-mata uang ditangani
    // layanan kurs (Fase 3) sebelum masuk ke sini.
    final idr = accounts.where((a) => a.currency == profile.displayCurrency);

    final liquid = idr
        .where((a) => a.type.isLiquid && !a.excludeFromDailyAllowance)
        .fold<int>(0, (s, a) => s + a.balance);

    final ccDue = idr
        .where((a) => a.type == AccountType.creditCard && a.balance < 0)
        .fold<int>(0, (s, a) => s - a.balance);

    // Alokasi goal: kontribusi bulanan goal yang belum tercapai.
    final goalAlloc = goals
        .where((g) => g.currentAmount < g.targetAmount)
        .fold<int>(0, (s, g) {
          final remaining = g.targetAmount - g.currentAmount;
          return s +
              (g.monthlyContribution < remaining
                  ? g.monthlyContribution
                  : remaining);
        });

    final commitDue = commitments.fold<int>(
      0,
      (s, c) => s + c.totalDueBetween(t, payday),
    );

    final free = liquid - goalAlloc - ccDue - commitDue;
    final r = profile.incomeType.reserveBps;
    final positive = free > 0 ? free : 0;
    final amount = positive * (10000 - r) ~/ (days * 10000);

    return DailyAllowance(
      amount: amount,
      freeBalance: free,
      liquidBalance: liquid,
      goalAllocation: goalAlloc,
      creditCardDue: ccDue,
      commitmentsDue: commitDue,
      daysUntilPayday: days,
      reserveBps: r,
      nextPayday: payday,
    );
  }
}
