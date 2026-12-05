import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/capture/import/staging.dart';
import '../../features/today/domain/best_card_recommender.dart';
import '../../features/today/domain/daily_allowance_service.dart';
import '../data/demo_seed.dart';
import '../data/finance_state.dart';
import '../models/transaction.dart';
import '../models/user_profile.dart';

/// Jam yang bisa di-override di test.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Penyimpanan data keuangan. Saat ini in-memory + data demo;
/// implementasi Firestore (`users/{uid}/...`) menggantikan ini setelah
/// proyek Firebase dikonfigurasi (lihat PROGRESS.md).
final financeProvider = NotifierProvider<FinanceNotifier, FinanceState>(
  FinanceNotifier.new,
);

class FinanceNotifier extends Notifier<FinanceState> {
  var _seq = 0;

  @override
  FinanceState build() => demoSeed(ref.read(clockProvider)());

  String newId() => 'local-${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  /// Simpan transaksi + update saldo akun secara atomik.
  void addTransaction(TransactionRecord tx, {String? toAccountId}) {
    final accounts = [
      for (final a in state.accounts)
        if (a.id == tx.accountId)
          a.copyWith(balance: a.balance + tx.signedAmount())
        else if (toAccountId != null && a.id == toAccountId)
          a.copyWith(balance: a.balance + tx.amount)
        else
          a,
    ];
    final txs = [...state.transactions, tx];
    if (tx.type == TxType.transfer && toAccountId != null) {
      final inId = newId();
      txs
        ..removeLast()
        ..add(tx.copyWith(pairedTransferId: inId))
        ..add(
          TransactionRecord(
            id: inId,
            accountId: toAccountId,
            type: TxType.transfer,
            amount: tx.amount,
            currency: tx.currency,
            categoryId: 'transfer',
            title: tx.title,
            date: tx.date,
            pairedTransferId: tx.id,
          ),
        );
    }
    state = state.copyWith(accounts: accounts, transactions: txs);
  }

  /// Commit hasil Staging Review (setara WriteBatch Firestore).
  void commitStaging(StagingSession session) {
    final c = StagingBuilder.toCommit(session, idGen: newId);
    final verified = c.verifiedTransactionIds.toSet();
    final txs = [
      for (final t in state.transactions)
        if (verified.contains(t.id))
          t.copyWith(isVerifiedByPdf: true)
        else if (c.pairUpdates[t.id] case final pid?)
          t.copyWith(
            pairedTransferId: pid,
            type: TxType.transfer,
            categoryId: 'transfer',
          )
        else
          t,
      ...c.newTransactions,
    ];
    final accounts = [
      for (final a in state.accounts)
        a.id == session.accountId
            ? a.copyWith(balance: a.balance + c.balanceDelta)
            : a,
    ];
    state = state.copyWith(transactions: txs, accounts: accounts);
  }

  void updateProfile(UserProfile profile) =>
      state = state.copyWith(profile: profile);

  void reorderAccounts(List<String> orderedIds) {
    state = state.copyWith(
      accounts: [
        for (final a in state.accounts)
          a.copyWith(order: orderedIds.indexOf(a.id)),
      ],
    );
  }

  /// Tandai tagihan lunas (1-tap) → maju ke siklus berikutnya.
  void markCommitmentPaid(String id) {
    state = state.copyWith(
      commitments: [
        for (final c in state.commitments)
          if (c.id == id)
            c.copyWith(
              isPaidThisCycle: true,
              remainingTenor: c.remainingTenor == null
                  ? null
                  : c.remainingTenor! - 1,
            )
          else
            c,
      ],
    );
  }
}

final dailyAllowanceProvider = Provider<DailyAllowance>((ref) {
  final s = ref.watch(financeProvider);
  return DailyAllowanceService.compute(
    today: ref.watch(clockProvider)(),
    profile: s.profile,
    accounts: s.accounts,
    commitments: s.commitments,
    goals: s.goals,
  );
});

/// Kategori belanja aktif untuk rekomendasi kartu (default: makan).
final activeSpendCategoryProvider =
    NotifierProvider<ActiveSpendCategory, String>(ActiveSpendCategory.new);

class ActiveSpendCategory extends Notifier<String> {
  @override
  String build() => 'food';
  void set(String id) => state = id;
}

final bestCardProvider = Provider<List<CardRecommendation>>((ref) {
  final s = ref.watch(financeProvider);
  return BestCardRecommender.rank(
    cards: s.creditCards,
    categoryId: ref.watch(activeSpendCategoryProvider),
    amount: 100000,
    today: ref.watch(clockProvider)(),
  );
});

/// 5 kategori pengeluaran tersering (untuk 1-tap di Catat Cepat).
final topCategoriesProvider = Provider<List<String>>((ref) {
  final s = ref.watch(financeProvider);
  final counts = <String, int>{};
  for (final t in s.transactions.where((t) => t.type == TxType.expense)) {
    counts[t.categoryId] = (counts[t.categoryId] ?? 0) + 1;
  }
  final ranked = counts.keys.toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  for (final fallback in [
    'food',
    'transport',
    'shopping',
    'bills',
    'coffee',
    'other',
  ]) {
    if (!ranked.contains(fallback)) ranked.add(fallback);
  }
  return ranked.take(5).toList();
});

/// Rekening terakhir yang dipakai (auto-rekening).
final lastUsedAccountProvider = Provider<String?>((ref) {
  final recent = ref.watch(financeProvider).recentTransactions;
  return recent.isEmpty ? null : recent.first.accountId;
});
