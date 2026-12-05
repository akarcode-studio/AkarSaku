import '../../../core/utils/date_helpers.dart';

/// Satu pergerakan uang yang bisa dipasangkan sebagai transfer.
class TransferCandidate {
  const TransferCandidate({
    required this.ref,
    required this.accountId,
    required this.date,
    required this.amount,
    required this.isCredit,
  });

  /// ID unik (mis. `row:3` untuk baris staging, `tx:abc` untuk transaksi DB).
  final String ref;
  final String accountId;
  final DateTime date;
  final int amount;
  final bool isCredit;
}

class TransferPair {
  const TransferPair({required this.outgoing, required this.incoming});
  final TransferCandidate outgoing;
  final TransferCandidate incoming;
}

/// Auto-Pair Transfer (SPEC.md §2.2 langkah 5): keluar −X di Akun A dan
/// masuk +X di Akun B (A ≠ B) dalam ±1 hari → `Transfer Sendiri (Paired)`.
abstract final class TransferPairingService {
  static const int toleranceDays = 1;

  static List<TransferPair> pair(List<TransferCandidate> items) {
    final outs = items.where((c) => !c.isCredit).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final ins = items.where((c) => c.isCredit).toList();
    final used = <String>{};
    final pairs = <TransferPair>[];

    for (final o in outs) {
      TransferCandidate? best;
      var bestDist = 1 << 30;
      for (final i in ins) {
        if (used.contains(i.ref)) continue;
        if (i.accountId == o.accountId || i.amount != o.amount) continue;
        final dist = DateHelpers.absDayDistance(o.date, i.date);
        if (dist > toleranceDays) continue;
        if (dist < bestDist) {
          best = i;
          bestDist = dist;
        }
      }
      if (best != null) {
        used.add(best.ref);
        pairs.add(TransferPair(outgoing: o, incoming: best));
      }
    }
    return pairs;
  }
}
