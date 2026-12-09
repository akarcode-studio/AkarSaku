import '../../../core/utils/date_helpers.dart';
import '../../../shared/models/transaction.dart';
import 'statement_models.dart';

/// Pasangan baris PDF ↔ transaksi existing yang dianggap sama.
class DuplicateMatch {
  const DuplicateMatch({required this.rowIndex, required this.transaction});
  final int rowIndex;
  final TransactionRecord transaction;
}

/// Anti-duplikat 2-Lapis (SPEC.md §2.2 + P0 Idempotent PDF Dedup):
/// 1. [findAlreadyImported]: mendeteksi baris PDF yang SUDAH pernah diimpor
///    (`isVerifiedByPdf == true`) pada akun yang sama (tanggal sama persis,
///    nominal sama, arah sama, dan deskripsi cocok). Setiap transaksi existing
///    hanya dipasangkan sekali sehingga 2 transaksi identik di hari yang sama
///    tetap aman.
/// 2. [findMatches]: mendeteksi catatan manual (`!isVerifiedByPdf`) dalam
///    toleransi ±1 hari + nominal & arah sama → ditandai `Merge`.
abstract final class DeduplicationService {
  static const int toleranceDays = 1;

  /// Lapisan 1: Baris yang sudah ada dari impor PDF sebelumnya (`Sudah Ada`).
  static List<DuplicateMatch> findAlreadyImported({
    required List<ParsedRow> rows,
    required String accountId,
    required List<TransactionRecord> existing,
  }) {
    final pdfExisting = existing
        .where((t) => t.accountId == accountId && t.isVerifiedByPdf)
        .toList();
    if (pdfExisting.isEmpty) return const [];

    final used = <String>{};
    final matches = <DuplicateMatch>[];

    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      final rowNorm = _normDesc(row.description);
      TransactionRecord? found;
      for (final tx in pdfExisting) {
        if (used.contains(tx.id)) continue;
        if (tx.amount != row.amount) continue;
        if (_txIsCredit(tx, row.isCredit) != row.isCredit) continue;
        if (DateHelpers.absDayDistance(row.date, tx.date) != 0) continue;
        if (_normDesc(tx.title) == rowNorm) {
          found = tx;
          break;
        }
      }
      if (found != null) {
        used.add(found.id);
        matches.add(DuplicateMatch(rowIndex: i, transaction: found));
      }
    }
    return matches;
  }

  /// Lapisan 2: Baris yang cocok dengan catatan manual (±1 hari & nominal sama).
  static List<DuplicateMatch> findMatches({
    required List<ParsedRow> rows,
    required String accountId,
    required List<TransactionRecord> existing,
    Set<int> excludeRowIndices = const {},
  }) {
    final candidates = existing
        .where((t) => t.accountId == accountId && !t.isVerifiedByPdf)
        .toList();
    final used = <String>{};
    final matches = <DuplicateMatch>[];

    for (var i = 0; i < rows.length; i++) {
      if (excludeRowIndices.contains(i)) continue;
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

  static bool _isCredit(TransactionRecord t) => t.type == TxType.income;

  /// Untuk transaksi yang sebelumnya berubah jadi `TxType.transfer` saat pair,
  /// izinkan pencocokan arah sesuai baris PDF jika nominal & judulnya sama.
  static bool _txIsCredit(TransactionRecord t, bool rowIsCredit) {
    if (t.type == TxType.transfer) return rowIsCredit;
    return t.type == TxType.income;
  }

  static String _normDesc(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}
