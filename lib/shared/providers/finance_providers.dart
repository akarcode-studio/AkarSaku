import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/capture/import/staging.dart';
import '../../features/commitments/domain/budget_evaluator.dart';
import '../../features/commitments/domain/recurring_commitment_service.dart';
import '../../features/today/domain/best_card_recommender.dart';
import '../../features/today/domain/daily_allowance_service.dart';
import '../../features/wallet/domain/reconciliation_service.dart';
import '../data/default_categories.dart';
import '../data/finance_change.dart';
import '../data/finance_state.dart';
import '../data/firestore_finance_store.dart';
import '../models/account.dart';
import '../models/budget.dart';
import '../models/commitment.dart';
import '../models/goal.dart';
import '../models/transaction.dart';
import '../models/user_profile.dart';
import '../services/notification_service.dart';
import 'auth_providers.dart';

/// Jam yang bisa di-override di test.
final clockProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Penyimpanan data keuangan.
///
/// - Mode lokal (Firebase belum dikonfigurasi): in-memory, mulai kosong.
/// - Mode Firebase: state mengikuti `users/{uid}/**` di Firestore; setiap
///   mutasi diterapkan optimistis ke state lalu ditulis sebagai satu
///   WriteBatch (saldo via `FieldValue.increment`).
final financeProvider = NotifierProvider<FinanceNotifier, FinanceState>(
  FinanceNotifier.new,
);

/// Data awal mode lokal (tanpa Firebase). Default kosong — app selalu
/// mulai dari nol; test boleh override dengan data contoh.
final localSeedProvider = Provider<FinanceState?>((_) => null);

class FinanceNotifier extends Notifier<FinanceState> {
  var _seq = 0;
  FirestoreFinanceStore? _store;

  /// Error sinkronisasi terakhir (untuk ditampilkan UI), atau null.
  Object? lastSyncError;

  @override
  FinanceState build() {
    _store = null;
    if (!ref.watch(firebaseEnabledProvider)) {
      return ref.read(localSeedProvider) ?? FinanceState.empty();
    }
    final user = ref.watch(authUserProvider).value;
    if (user == null) return FinanceState.empty();

    final store = FirestoreFinanceStore(ref.read(firestoreProvider), user.uid);
    _store = store;
    final sub = store.watch().listen(
      (s) => state = s,
      onError: (Object e) => lastSyncError = e,
    );
    ref.onDispose(sub.cancel);
    return FinanceState.empty(user.displayName ?? 'Kamu', false);
  }

  String newId() =>
      _store?.newId() ??
      'local-${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  /// Terapkan perubahan ke Firestore (no-op di mode lokal).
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
    final nextTxs = [...state.transactions, ...written];
    final updatedBudgets = <Budget>[];
    final nextBudgets = <Budget>[];
    final now = ref.read(clockProvider)();
    for (final b in state.budgets) {
      if (tx.type == TxType.expense && b.categoryId == tx.categoryId) {
        final eval = BudgetEvaluator.evaluate(
          budget: b,
          transactions: nextTxs,
          today: now,
        );
        if (eval.shouldSend100Alert || eval.shouldSend80Alert) {
          final updated = b.copyWith(
            alert80Sent:
                b.alert80Sent ||
                eval.shouldSend80Alert ||
                eval.shouldSend100Alert,
            alert100Sent: b.alert100Sent || eval.shouldSend100Alert,
          );
          updatedBudgets.add(updated);
          nextBudgets.add(updated);
          _notifyBudgetAlert(
            id: b.id.hashCode.abs() % 100000,
            categoryName: categoryById(b.categoryId).name,
            spent: eval.spent,
            limit: b.limitAmount,
          );
          continue;
        }
      }
      nextBudgets.add(b);
    }

    state = state.copyWith(
      accounts: accounts,
      transactions: nextTxs,
      budgets: nextBudgets,
    );
    return _persist(
      FinanceChange(
        upsertTransactions: written,
        upsertBudgets: updatedBudgets,
        balanceDeltas: deltas,
      ),
    );
  }

  void _notifyBudgetAlert({
    required int id,
    required String categoryName,
    required int spent,
    required int limit,
  }) {
    // Aman dipanggil di test/headless tanpa plugin platform.
    ref
        .read(notificationServiceProvider)
        .showBudgetAlert(
          id: id,
          categoryName: categoryName,
          spent: spent,
          limit: limit,
        )
        .catchError((Object _) {});
  }

  /// Perbarui transaksi (mis. edit kategori / catatan) dan sinkronkan ke Firestore.
  Future<void> updateTransaction(TransactionRecord updated) {
    final exists = state.transactions.any((t) => t.id == updated.id);
    if (!exists) return Future.value();
    state = state.copyWith(
      transactions: [
        for (final t in state.transactions) t.id == updated.id ? updated : t,
      ],
    );
    return _persist(FinanceChange(upsertTransactions: [updated]));
  }

  /// Hapus satu transaksi dan kembalikan dampak saldonya secara atomik.
  Future<void> deleteTransaction(String txId) {
    final matches = state.transactions.where((t) => t.id == txId).toList();
    if (matches.isEmpty) return Future.value();
    final tx = matches.first;
    final reverseDelta = -tx.signedAmount();
    final nextAccounts = [
      for (final a in state.accounts)
        a.id == tx.accountId
            ? a.copyWith(balance: a.balance + reverseDelta)
            : a,
    ];
    state = state.copyWith(
      accounts: nextAccounts,
      transactions: [
        for (final t in state.transactions)
          if (t.id != txId) t,
      ],
    );
    return _persist(
      FinanceChange(
        deleteTransactionIds: [txId],
        balanceDeltas: {tx.accountId: reverseDelta},
      ),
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
    state = state.copyWith(profile: profile, needsOnboarding: false);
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

  /// Hapus rekening dari daftar & sinkronkan ke Firestore.
  Future<void> deleteAccount(String accountId) {
    final exists = state.accounts.any((a) => a.id == accountId);
    if (!exists) return Future.value();
    state = state.copyWith(
      accounts: [
        for (final a in state.accounts)
          if (a.id != accountId) a,
      ],
    );
    return _persist(FinanceChange(deleteAccountIds: [accountId]));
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

  /// Tambah tagihan / cicilan / langganan baru + jadwalkan pengingat H-1/hari-H jam 09:00.
  Future<void> addCommitment(Commitment commitment) {
    state = state.copyWith(commitments: [...state.commitments, commitment]);
    ref
        .read(notificationServiceProvider)
        .scheduleBillReminders(
          baseId: commitment.id.hashCode.abs() % 10000,
          billTitle: commitment.title,
          amount: commitment.amount,
          dueDate: commitment.nextDueDate,
        )
        .catchError((Object _) {});
    return _persist(FinanceChange(upsertCommitments: [commitment]));
  }

  /// Proses semua komitmen berulang yang sudah jatuh tempo hari ini secara otomatis.
  Future<int> processDueRecurringCommitments({
    required String accountId,
  }) async {
    final today = ref.read(clockProvider)();
    final res = RecurringCommitmentService.processDue(
      commitments: state.commitments,
      accountId: accountId,
      today: today,
      idGen: newId,
    );
    if (!res.hasChanges) return 0;

    final updatedById = {for (final c in res.updatedCommitments) c.id: c};
    final nextCommitments = [
      for (final c in state.commitments) updatedById[c.id] ?? c,
    ];
    final nextAccounts = [
      for (final a in state.accounts)
        a.id == accountId ? a.copyWith(balance: a.balance - res.totalDebit) : a,
    ];
    state = state.copyWith(
      accounts: nextAccounts,
      commitments: nextCommitments,
      transactions: [...state.transactions, ...res.generatedTransactions],
    );
    await _persist(
      FinanceChange(
        upsertCommitments: res.updatedCommitments,
        upsertTransactions: res.generatedTransactions,
        balanceDeltas: {accountId: -res.totalDebit},
      ),
    );
    return res.generatedTransactions.length;
  }

  /// Tambah atau perbarui budget kategori.
  Future<void> upsertBudget(Budget budget) {
    final exists = state.budgets.any((b) => b.id == budget.id);
    final next = exists
        ? [for (final b in state.budgets) b.id == budget.id ? budget : b]
        : [...state.budgets, budget];
    state = state.copyWith(budgets: next);
    return _persist(FinanceChange(upsertBudgets: [budget]));
  }

  /// Tambah target tabungan / dana darurat baru.
  Future<void> addGoal(Goal goal) {
    state = state.copyWith(goals: [...state.goals, goal]);
    return _persist(FinanceChange(upsertGoals: [goal]));
  }

  /// Setor dana ke Goal (Pay Yourself First / nabung manual).
  Future<void> contributeGoal({
    required String goalId,
    required int amount,
    String? fromAccountId,
  }) {
    if (amount <= 0) return Future.value();
    final goals = state.goals.where((g) => g.id == goalId).toList();
    if (goals.isEmpty) return Future.value();
    final updatedGoal = goals.first.copyWith(
      currentAmount: goals.first.currentAmount + amount,
    );
    final deltas = fromAccountId == null
        ? const <String, int>{}
        : {fromAccountId: -amount};
    final nextAccounts = [
      for (final a in state.accounts)
        if (deltas[a.id] case final d?)
          a.copyWith(balance: a.balance + d)
        else
          a,
    ];
    final tx = fromAccountId == null
        ? null
        : TransactionRecord(
            id: newId(),
            accountId: fromAccountId,
            type: TxType.expense,
            amount: amount,
            currency: 'IDR',
            categoryId: 'savings',
            title: 'Tabungan: ${updatedGoal.title}',
            date: ref.read(clockProvider)(),
          );
    state = state.copyWith(
      accounts: nextAccounts,
      goals: [for (final g in state.goals) g.id == goalId ? updatedGoal : g],
      transactions: tx == null
          ? state.transactions
          : [...state.transactions, tx],
    );
    return _persist(
      FinanceChange(
        upsertGoals: [updatedGoal],
        upsertTransactions: tx == null ? const [] : [tx],
        balanceDeltas: deltas,
      ),
    );
  }

  /// Pulihkan seluruh data dari backup terenkripsi AES-256-GCM.
  Future<void> restoreFromBackup(FinanceState restored) {
    state = restored.copyWith(needsOnboarding: false);
    return _persist(
      FinanceChange(
        profile: restored.profile,
        upsertAccounts: restored.accounts,
        upsertTransactions: restored.transactions,
        upsertCommitments: restored.commitments,
        upsertBudgets: restored.budgets,
        upsertGoals: restored.goals,
      ),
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
