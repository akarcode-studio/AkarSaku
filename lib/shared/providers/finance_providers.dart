import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/capture/import/staging.dart';
import '../../features/today/domain/best_card_recommender.dart';
import '../../features/today/domain/daily_allowance_service.dart';
import '../../features/wallet/domain/reconciliation_service.dart';
import '../data/demo_seed.dart';
import '../data/finance_change.dart';
import '../data/finance_state.dart';
import '../data/firestore_finance_store.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import '../models/user_profile.dart';
import 'auth_providers.dart';

/// Jam yang bisa di-override di test.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Penyimpanan data keuangan.
///
/// - Mode demo (Firebase belum dikonfigurasi): in-memory + data contoh.
/// - Mode Firebase: state mengikuti `users/{uid}/**` di Firestore; setiap
///   mutasi diterapkan optimistis ke state lalu ditulis sebagai satu
///   WriteBatch (saldo via `FieldValue.increment`).
final financeProvider = NotifierProvider<FinanceNotifier, FinanceState>(
  FinanceNotifier.new,
);

FinanceState emptyFinanceState([String name = 'Kamu']) => FinanceState(
  profile: UserProfile(displayName: name),
  accounts: const [],
  transactions: const [],
  commitments: const [],
  goals: const [],
  budgets: const [],
);

class FinanceNotifier extends Notifier<FinanceState> {
  var _seq = 0;
  FirestoreFinanceStore? _store;

  /// Error sinkronisasi terakhir (untuk ditampilkan UI), atau null.
  Object? lastSyncError;

  @override
  FinanceState build() {
    _store = null;
    if (!ref.watch(firebaseEnabledProvider)) {
      return demoSeed(ref.read(clockProvider)());
    }
    final user = ref.watch(authUserProvider).value;
    if (user == null) return emptyFinanceState();

    final store = FirestoreFinanceStore(ref.read(firestoreProvider), user.uid);
    _store = store;
    final sub = store.watch().listen(
      (s) => state = s,
      onError: (Object e) => lastSyncError = e,
    );
    ref.onDispose(sub.cancel);
    return emptyFinanceState(user.displayName ?? 'Kamu');
  }

  String newId() =>
      _store?.newId() ??
      'local-${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  /// Terapkan perubahan ke Firestore (no-op di mode demo).
  Future<void> _persist(FinanceChange change) async {
    final store = _store;
    if (store == null) return;
    try {
      await store.apply(change);
    } on Object catch (e) {
      // Jangan log isi data (SECURITY.md: Zero Sensitive Logging).
      lastSyncError = e;
      debugPrint('AkarSaku sync gagal: ${e.runtimeType}');
    }
  }

  /// Simpan transaksi + update saldo akun secara atomik.
  Future<void> addTransaction(TransactionRecord tx, {String? toAccountId}) {
    final deltas = <String, int>{tx.accountId: tx.signedAmount()};
    if (toAccountId != null) {
      deltas[toAccountId] = (deltas[toAccountId] ?? 0) + tx.amount;
    }
    final accounts = [
      for (final a in state.accounts)
        if (deltas[a.id] case final d?)
          a.copyWith(balance: a.balance + d)
        else
          a,
    ];
    var written = [tx];
    if (tx.type == TxType.transfer && toAccountId != null) {
      final inId = newId();
      written = [
        tx.copyWith(pairedTransferId: inId),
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
      ];
    }
    state = state.copyWith(
      accounts: accounts,
      transactions: [...state.transactions, ...written],
    );
    return _persist(
      FinanceChange(upsertTransactions: written, balanceDeltas: deltas),
    );
  }

  /// Commit hasil Staging Review sebagai satu WriteBatch.
  Future<void> commitStaging(StagingSession session) {
    final c = StagingBuilder.toCommit(session, idGen: newId);
    final verified = c.verifiedTransactionIds.toSet();
    final changed = <TransactionRecord>[];
    final txs = <TransactionRecord>[];
    for (final t in state.transactions) {
      TransactionRecord? u;
      if (verified.contains(t.id)) {
        u = t.copyWith(isVerifiedByPdf: true);
      } else if (c.pairUpdates[t.id] case final pid?) {
        u = t.copyWith(
          pairedTransferId: pid,
          type: TxType.transfer,
          categoryId: 'transfer',
        );
      }
      if (u != null) changed.add(u);
      txs.add(u ?? t);
    }
    txs.addAll(c.newTransactions);
    final accounts = [
      for (final a in state.accounts)
        a.id == session.accountId
            ? a.copyWith(balance: a.balance + c.balanceDelta)
            : a,
    ];
    state = state.copyWith(transactions: txs, accounts: accounts);
    return _persist(
      FinanceChange(
        upsertTransactions: [...changed, ...c.newTransactions],
        balanceDeltas: {session.accountId: c.balanceDelta},
      ),
    );
  }

  Future<void> updateProfile(UserProfile profile) {
    state = state.copyWith(profile: profile);
    return _persist(FinanceChange(profile: profile));
  }

  /// Tambah rekening / dompet / kartu kredit baru.
  Future<void> addAccount(Account account) {
    final a = account.copyWith(order: state.accounts.length);
    state = state.copyWith(accounts: [...state.accounts, a]);
    return _persist(FinanceChange(upsertAccounts: [a]));
  }

  Future<void> reorderAccounts(List<String> orderedIds) {
    final accounts = [
      for (final a in state.accounts)
        a.copyWith(order: orderedIds.indexOf(a.id)),
    ];
    state = state.copyWith(accounts: accounts);
    return _persist(FinanceChange(upsertAccounts: accounts));
  }

  /// Perbarui tampilan/metadata rekening (tema kartu, wallpaper, nomor samaran, dll).
  Future<void> updateAccount(Account updated) {
    state = state.copyWith(
      accounts: [
        for (final a in state.accounts) a.id == updated.id ? updated : a,
      ],
    );
    return _persist(FinanceChange(upsertAccounts: [updated]));
  }

  /// Cocokkan saldo rekening dengan saldo aktual dari bank/e-wallet.
  Future<void> reconcileAccount({
    required String accountId,
    required int actualBalance,
    bool createAdjustmentTx = true,
    String? note,
  }) {
    final account = state.accountById(accountId);
    if (account == null) return Future.value();
    final now = ref.read(clockProvider)();
    final plan = ReconciliationService.compute(
      account: account,
      actualBalance: actualBalance,
    );
    final adjustment = createAdjustmentTx
        ? ReconciliationService.buildAdjustmentTransaction(
            account: account,
            plan: plan,
            id: newId(),
            now: now,
            note: note,
          )
        : null;
    final updatedAccount = account.copyWith(
      balance: actualBalance,
      completenessPct: 100,
      lastReconciledAt: now,
    );
    state = state.copyWith(
      accounts: [
        for (final a in state.accounts) a.id == accountId ? updatedAccount : a,
      ],
      transactions: adjustment == null
          ? state.transactions
          : [...state.transactions, adjustment],
    );
    return _persist(
      FinanceChange(
        upsertAccounts: [updatedAccount],
        upsertTransactions: adjustment == null ? const [] : [adjustment],
      ),
    );
  }

  /// Aktifkan/matikan Mode Utang Longgar pada kartu kredit.
  Future<void> toggleLooseDebtMode(String accountId, bool enabled) {
    final account = state.accountById(accountId);
    if (account == null || account.ccMeta == null) return Future.value();
    final updated = account.copyWith(
      ccMeta: account.ccMeta!.copyWith(isLooseDebtMode: enabled),
    );
    state = state.copyWith(
      accounts: [
        for (final a in state.accounts) a.id == accountId ? updated : a,
      ],
    );
    return _persist(FinanceChange(upsertAccounts: [updated]));
  }

  /// Tandai tagihan lunas (1-tap) → maju ke siklus berikutnya.
  Future<void> markCommitmentPaid(String id) {
    final changed = [
      for (final c in state.commitments)
        if (c.id == id)
          c.copyWith(
            isPaidThisCycle: true,
            remainingTenor: c.remainingTenor == null
                ? null
                : c.remainingTenor! - 1,
          ),
    ];
    if (changed.isEmpty) return Future.value();
    state = state.copyWith(
      commitments: [
        for (final c in state.commitments) c.id == id ? changed.single : c,
      ],
    );
    return _persist(FinanceChange(upsertCommitments: changed));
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
