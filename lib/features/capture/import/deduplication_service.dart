import '../../../core/utils/date_helpers.dart';
import '../../../shared/models/transaction.dart';
import 'statement_models.dart';

/// Pasangan baris PDF ↔ transaksi manual yang dianggap sama.
class DuplicateMatch {
  const DuplicateMatch({required this.rowIndex, required this.transaction});
  final int rowIndex;
  final TransactionRecord transaction;
}

/// Anti-duplikat (SPEC.md §2.2 langkah 4):
/// cocok jika `|tglPdf − tglManual| ≤ 1 hari` DAN nominal sama
/// (dan arah uang sama), pada akun yang sama. Tiap transaksi manual hanya
/// boleh dipakai sekali; pilih yang tanggalnya paling dekat.
abstract final class DeduplicationService {
  static const int toleranceDays = 1;

  static List<DuplicateMatch> findMatches({
    required List<ParsedRow> rows,
    required String accountId,
    required List<TransactionRecord> existing,
  }) {
    final candidates = existing
        .where((t) => t.accountId == accountId && !t.isVerifiedByPdf)
        .toList();
    final used = <String>{};
    final matches = <DuplicateMatch>[];

    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      TransactionRecord? best;
      var bestDist = 1 << 30;
      for (final tx in candidates) {
        if (used.contains(tx.id)) continue;
        if (tx.amount != row.amount) continue;
        if (_isCredit(tx) != row.isCredit) continue;
        final dist = DateHelpers.absDayDistance(row.date, tx.date);
        if (dist > toleranceDays) continue;
        if (dist < bestDist) {
          best = tx;
          bestDist = dist;
        }
      }
      if (best != null) {
        used.add(best.id);
        matches.add(DuplicateMatch(rowIndex: i, transaction: best));
      }
    }
    return matches;
  }

  /// Transfer manual dicatat sebagai keluar dari akun sumber.
  static bool _isCredit(TransactionRecord t) => t.type == TxType.income;
}
