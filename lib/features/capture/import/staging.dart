import 'package:flutter/foundation.dart';

import '../../../core/utils/date_helpers.dart';
import '../../../shared/models/account.dart';
import '../../../shared/models/transaction.dart';
import 'balance_validator.dart';
import 'category_guesser.dart';
import 'deduplication_service.dart';
import 'statement_models.dart';
import 'transfer_pairing_service.dart';

enum StagingStatus {
  /// Transaksi baru (+ tebakan kategori).
  baru('Baru'),

  /// Cocok dengan catatan manual → merge, set `isVerifiedByPdf`.
  merge('Merge'),

  /// Transfer ke/dari rekening sendiri.
  pair('Pair'),

  /// Sudah pernah diimpor dari PDF sebelumnya → otomatis dilewati.
  alreadyImported('Sudah Ada'),

  /// Tidak diimpor: pergerakan antar kantong, atau nominal < Rp 1.
  skip('Lewati');

  const StagingStatus(this.label);
  final String label;
}

/// Mode pembaruan saldo rekening saat menyimpan e-statement.
enum BalanceApplyMode {
  /// Jangkar saldo ke Saldo Akhir PDF (+ transaksi manual setelah tanggal akhir PDF).
  anchorToClosing,

  /// Impor mutasi bulan lampau (backfill): saldo berjalan saat ini tidak diubah.
  historicalNoChange,

  /// Tambahkan selisih baris baru (`balance + balanceDelta`).
  deltaOnly,
}

@immutable
class StagingItem {
  const StagingItem({
    required this.index,
    required this.row,
    required this.status,
    required this.categoryId,
    this.included = true,
    this.matchedTx,
    this.pairedRef,
  });

  final int index;
  final ParsedRow row;
  final StagingStatus status;
  final String categoryId;
  final bool included;
  final TransactionRecord? matchedTx;

  /// Referensi pasangan transfer (`tx:<id>` atau `row:<i>`).
  final String? pairedRef;

  StagingItem copyWith({String? categoryId, bool? included}) => StagingItem(
    index: index,
    row: row,
    status: status,
    categoryId: categoryId ?? this.categoryId,
    included: included ?? this.included,
    matchedTx: matchedTx,
    pairedRef: pairedRef,
  );
}

@immutable
class StagingSession {
  const StagingSession({
    required this.accountId,
    required this.statement,
    required this.balanceCheck,
    required this.items,
  });

  final String accountId;
  final ParsedStatement statement;
  final BalanceCheck balanceCheck;
  final List<StagingItem> items;

  int count(StagingStatus s) => items.where((i) => i.status == s).length;

  /// Tanggal akhir efektif dari e-statement ini.
  DateTime? get effectiveEndDate {
    if (statement.periodEnd != null) {
      return DateHelpers.dateOnly(statement.periodEnd!);
    }
    if (statement.rows.isEmpty) return null;
    var maxDate = DateHelpers.dateOnly(statement.rows.first.date);
    for (final r in statement.rows) {
      final d = DateHelpers.dateOnly(r.date);
      if (d.isAfter(maxDate)) maxDate = d;
    }
    return maxDate;
  }

  /// Apakah e-statement ini lebih lama dari statement terakhir akun (backfill historis).
  bool isHistoricalFor(Account? existingAccount) {
    final lastEnd = existingAccount?.lastStatementEndDate;
    final thisEnd = effectiveEndDate;
    if (lastEnd == null || thisEnd == null) return false;
    return thisEnd.isBefore(DateHelpers.dateOnly(lastEnd));
  }

  /// Mode saldo terbaik secara default agar saldo selalu akurat.
  BalanceApplyMode defaultBalanceMode({
    required Account? existingAccount,
    required bool isNewAccount,
  }) {
    if (isNewAccount) return BalanceApplyMode.deltaOnly;
    if (isHistoricalFor(existingAccount)) {
      return BalanceApplyMode.historicalNoChange;
    }
    if (balanceCheck.isBalanced) return BalanceApplyMode.anchorToClosing;
    return BalanceApplyMode.deltaOnly;
  }

  /// Hitung estimasi saldo akhir rekening setelah impor sesuai [mode].
  int computeResultingBalance({
    required int currentBalance,
    required List<TransactionRecord> existingTransactions,
    required BalanceApplyMode mode,
  }) {
    switch (mode) {
      case BalanceApplyMode.historicalNoChange:
        return currentBalance;
      case BalanceApplyMode.anchorToClosing:
        final end = effectiveEndDate;
        var postManualDelta = 0;
        if (end != null) {
          for (final t in existingTransactions) {
            if (t.accountId == accountId &&
                !t.isVerifiedByPdf &&
                DateHelpers.dateOnly(t.date).isAfter(end)) {
              postManualDelta += t.signedAmount();
            }
          }
        }
        return balanceCheck.closingRupiah + postManualDelta;
      case BalanceApplyMode.deltaOnly:
        var delta = 0;
        for (final item in items.where((i) => i.included)) {
          if (item.status == StagingStatus.baru ||
              item.status == StagingStatus.pair) {
            delta += item.row.signed;
          }
        }
        return currentBalance + delta;
    }
  }

  StagingSession updateItem(int index, StagingItem Function(StagingItem) f) =>
      StagingSession(
        accountId: accountId,
        statement: statement,
        balanceCheck: balanceCheck,
        items: [for (final i in items) i.index == index ? f(i) : i],
      );
}

/// Hasil akhir yang siap di-commit atomik (WriteBatch).
@immutable
class StagingCommit {
  const StagingCommit({
    required this.newTransactions,
    required this.verifiedTransactionIds,
    required this.pairUpdates,
    required this.balanceDelta,
  });

  final List<TransactionRecord> newTransactions;
  final List<String> verifiedTransactionIds;

  /// txId existing → id transaksi baru pasangannya.
  final Map<String, String> pairUpdates;

  /// Perubahan saldo akun target dari transaksi BARU saja (merge tidak
  /// mengubah saldo karena sudah tercatat).
  final int balanceDelta;
}

abstract final class StagingBuilder {
  /// Deteksi apakah baris mutasi adalah transfer dari/ke nama pemilik akun sendiri.
  static bool isLikelyOwnTransfer(String description, String? ownerName) {
    if (ownerName == null) return false;
    final parts = ownerName
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((p) => p.length >= 3 && p != 'kamu')
        .toList();
    if (parts.isEmpty) return false;
    final d = description.toLowerCase();
    final isTransferSyntax =
        d.contains('transfer') ||
        d.contains('trsf') ||
        d.contains('bi-fast') ||
        d.contains('bif ');
    if (!isTransferSyntax) return false;
    return parts.any(d.contains);
  }

  /// Pipeline: BalanceValidator → AlreadyImported → Dedup Manual → TransferPairing → status.
  static StagingSession build({
    required ParsedStatement statement,
    required String accountId,
    required List<TransactionRecord> existing,
    String? ownerName,
  }) {
    final rows = statement.rows;
    final check = BalanceValidator.validate(statement);

    bool skipped(int i) => rows[i].isInternal || rows[i].amount <= 0;

    final importable = [
      for (var i = 0; i < rows.length; i++)
        if (!skipped(i)) i,
    ];
    final importableRows = [for (final i in importable) rows[i]];

    // Lapisan 1: baris yang SUDAH pernah diimpor dari PDF sebelumnya.
    final already = {
      for (final m in DeduplicationService.findAlreadyImported(
        rows: importableRows,
        accountId: accountId,
        existing: existing,
      ))
        importable[m.rowIndex]: m.transaction,
    };

    // Lapisan 2: baris non-already yang cocok dengan catatan manual (±1 hari).
    final excludeImportable = {
      for (var idx = 0; idx < importable.length; idx++)
        if (already.containsKey(importable[idx])) idx,
    };
    final dupes = {
      for (final m in DeduplicationService.findMatches(
        rows: importableRows,
        accountId: accountId,
        existing: existing,
        excludeRowIndices: excludeImportable,
      ))
        importable[m.rowIndex]: m.transaction,
    };

    // Kandidat pairing: baris non-duplikat di akun ini vs transaksi DB di akun lain.
    final candidates = <TransferCandidate>[
      for (var i = 0; i < rows.length; i++)
        if (!skipped(i) && !already.containsKey(i) && !dupes.containsKey(i))
          TransferCandidate(
            ref: 'row:$i',
            accountId: accountId,
            date: rows[i].date,
            amount: rows[i].amount,
            isCredit: rows[i].isCredit,
          ),
      for (final t in existing)
        if (t.accountId != accountId && t.pairedTransferId == null)
          TransferCandidate(
            ref: 'tx:${t.id}',
            accountId: t.accountId,
            date: t.date,
            amount: t.amount,
            isCredit: t.type == TxType.income,
          ),
    ];
    final pairOf = <int, String>{};
    for (final p in TransferPairingService.pair(candidates)) {
      final a = p.outgoing.ref, b = p.incoming.ref;
      if (a.startsWith('row:') && b.startsWith('tx:')) {
        pairOf[int.parse(a.substring(4))] = b;
      } else if (b.startsWith('row:') && a.startsWith('tx:')) {
        pairOf[int.parse(b.substring(4))] = a;
      }
    }

    final items = <StagingItem>[
      for (var i = 0; i < rows.length; i++)
        if (skipped(i))
          StagingItem(
            index: i,
            row: rows[i],
            status: StagingStatus.skip,
            categoryId: 'transfer',
            included: false,
          )
        else if (already[i] case final tx?)
          StagingItem(
            index: i,
            row: rows[i],
            status: StagingStatus.alreadyImported,
            categoryId: tx.categoryId,
            included: false,
            matchedTx: tx,
          )
        else if (dupes[i] case final tx?)
          StagingItem(
            index: i,
            row: rows[i],
            status: StagingStatus.merge,
            categoryId: tx.categoryId,
            matchedTx: tx,
          )
        else if (pairOf[i] case final ref?)
          StagingItem(
            index: i,
            row: rows[i],
            status: StagingStatus.pair,
            categoryId: 'transfer',
            pairedRef: ref,
          )
        else
          StagingItem(
            index: i,
            row: rows[i],
            status: StagingStatus.baru,
            categoryId: isLikelyOwnTransfer(rows[i].description, ownerName)
                ? 'transfer'
                : CategoryGuesser.guess(
                    rows[i].description,
                    isCredit: rows[i].isCredit,
                  ),
          ),
    ];

    return StagingSession(
      accountId: accountId,
      statement: statement,
      balanceCheck: check,
      items: items,
    );
  }

  /// Ubah sesi staging menjadi operasi tulis. [idGen] menghasilkan ID baru.
  static StagingCommit toCommit(
    StagingSession s, {
    required String Function() idGen,
    String currency = 'IDR',
  }) {
    final newTx = <TransactionRecord>[];
    final verified = <String>[];
    final pairs = <String, String>{};
    var delta = 0;

    for (final item in s.items.where((i) => i.included)) {
      switch (item.status) {
        case StagingStatus.skip:
        case StagingStatus.alreadyImported:
          break;
        case StagingStatus.merge:
          verified.add(item.matchedTx!.id);
        case StagingStatus.pair:
        case StagingStatus.baru:
          final id = idGen();
          final isPair = item.status == StagingStatus.pair;
          final isOwnTransfer = item.categoryId == 'transfer';
          final pairedTxId = isPair && item.pairedRef!.startsWith('tx:')
              ? item.pairedRef!.substring(3)
              : null;
          newTx.add(
            TransactionRecord(
              id: id,
              accountId: s.accountId,
              type: (isPair || isOwnTransfer)
                  ? TxType.transfer
                  : (item.row.isCredit ? TxType.income : TxType.expense),
              amount: item.row.amount,
              currency: currency,
              categoryId: item.categoryId,
              title: item.row.description,
              note: item.row.pocket == null
                  ? null
                  : 'Kantong: ${item.row.pocket}',
              date: item.row.date,
              isVerifiedByPdf: true,
              pairedTransferId: pairedTxId,
            ),
          );
          if (pairedTxId != null) pairs[pairedTxId] = id;
          delta += item.row.signed;
      }
    }
    return StagingCommit(
      newTransactions: newTx,
      verifiedTransactionIds: verified,
      pairUpdates: pairs,
      balanceDelta: delta,
    );
  }
}
