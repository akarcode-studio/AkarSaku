import '../../../core/utils/date_helpers.dart';
import '../../../shared/data/default_categories.dart';
import '../../../shared/data/finance_state.dart';
import '../../../shared/models/transaction.dart';
import 'daily_allowance_service.dart';

enum NudgeTone { info, warning, danger }

class Nudge {
  const Nudge(this.message, this.tone);
  final String message;
  final NudgeTone tone;
}

/// Maksimal 1 nudge per hari: pilih aturan prioritas tertinggi.
/// Pesan TIDAK menyebut nominal (aman saat Privacy Mode).
abstract final class NudgeService {
  static Nudge? pick(FinanceState s, DailyAllowance a, DateTime today) {
    if (a.isDeficit) {
      return const Nudge(
        'Saldo bebas defisit. Hentikan dulu pengeluaran non-esensial sampai gajian.',
        NudgeTone.danger,
      );
    }

    // Budget bulan ini ≥ 80%.
    for (final b in s.budgets) {
      final spent = s.transactions
          .where(
            (t) =>
                t.type == TxType.expense &&
                t.categoryId == b.categoryId &&
                t.date.year == today.year &&
                t.date.month == today.month,
          )
          .fold<int>(0, (x, t) => x + t.amount);
      if (b.limitAmount > 0 && spent * 100 >= b.limitAmount * 80) {
        final pct = spent * 100 ~/ b.limitAmount;
        return Nudge(
          'Budget ${categoryById(b.categoryId).name} sudah $pct%. Rem sedikit, ya.',
          pct >= 100 ? NudgeTone.danger : NudgeTone.warning,
        );
      }
    }

    // Latte factor: ≥ 3 jajan kopi dalam 7 hari terakhir.
    final weekAgo = DateTime(today.year, today.month, today.day - 7);
    final coffee = s.transactions
        .where((t) => t.categoryId == 'coffee' && t.date.isAfter(weekAgo))
        .length;
    if (coffee >= 3) {
      return Nudge(
        '$coffee kali jajan kopi minggu ini. Coba Tantangan Hemat 7 Hari?',
        NudgeTone.info,
      );
    }

    final daysLeft = DateHelpers.daysUntilPayday(today, s.profile.paydayDate);
    if (daysLeft <= 3) {
      return Nudge(
        'Gajian tinggal $daysLeft hari lagi. Tahan sebentar!',
        NudgeTone.info,
      );
    }
    return null;
  }
}
