import 'package:flutter/foundation.dart';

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

  /// Tidak diimpor: pergerakan antar kantong, atau nominal < Rp 1.
  skip('Lewati');

  const StagingStatus(this.label);
  final String label;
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
  /// Pipeline: BalanceValidator → Dedup → TransferPairing → status.
  static StagingSession build({
    required ParsedStatement statement,
    required String accountId,
    required List<TransactionRecord> existing,
  }) {
    final rows = statement.rows;
    final check = BalanceValidator.validate(statement);

    bool skipped(int i) => rows[i].isInternal || rows[i].amount <= 0;

    // Dedup hanya untuk baris yang akan diimpor (indeks dipetakan balik).
    final importable = [
      for (var i = 0; i < rows.length; i++)
        if (!skipped(i)) i,
    ];
    final dupes = {
      for (final m in DeduplicationService.findMatches(
        rows: [for (final i in importable) rows[i]],
        accountId: accountId,
        existing: existing,
      ))
        importable[m.rowIndex]: m.transaction,
    };

    // Kandidat pairing: baris non-duplikat di akun ini vs transaksi DB
    // di akun lain.
    final candidates = <TransferCandidate>[
      for (var i = 0; i < rows.length; i++)
        if (!skipped(i) && !dupes.containsKey(i))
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
      // Hanya pasangan baris↔transaksi akun lain yang relevan.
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
            categoryId: CategoryGuesser.guess(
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
          break;
        case StagingStatus.merge:
          verified.add(item.matchedTx!.id);
        case StagingStatus.pair:
        case StagingStatus.baru:
          final id = idGen();
          final isPair = item.status == StagingStatus.pair;
          final pairedTxId = isPair && item.pairedRef!.startsWith('tx:')
              ? item.pairedRef!.substring(3)
              : null;
          newTx.add(
            TransactionRecord(
              id: id,
              accountId: s.accountId,
              type: isPair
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
