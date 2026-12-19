import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/account.dart';
import '../models/budget.dart';
import '../models/commitment.dart';
import '../models/goal.dart';
import '../models/transaction.dart';
import '../models/user_profile.dart';
import 'finance_change.dart';
import 'finance_state.dart';
import 'firestore_codec.dart';

/// Sinkronisasi data keuangan dengan Firestore di `users/{uid}/**`
/// (SCHEMA.md). Semua query terisolasi per uid sesuai `firestore.rules`.
class FirestoreFinanceStore {
  FirestoreFinanceStore(this._db, this.uid);

  final FirebaseFirestore _db;
  final String uid;

  DocumentReference<Map<String, dynamic>> get _user => _db.doc('users/$uid');
  CollectionReference<Map<String, dynamic>> _col(String name) =>
      _user.collection(name);

  /// Stream gabungan profil + 5 koleksi. Memancarkan setelah semua sumber
  /// mengirim snapshot pertama.
  Stream<FinanceState> watch() {
    late final StreamController<FinanceState> ctrl;
    final subs = <StreamSubscription<Object?>>[];

    UserProfile? profile;
    var needsOnboarding = false;
    List<Account>? accounts;
    List<TransactionRecord>? txs;
    List<Commitment>? commitments;
    List<Goal>? goals;
    List<Budget>? budgets;

    void emit() {
      if (profile == null ||
          accounts == null ||
          txs == null ||
          commitments == null ||
          goals == null ||
          budgets == null) {
        return;
      }
      ctrl.add(
        FinanceState(
          profile: profile!,
          accounts: accounts!,
          transactions: txs!,
          commitments: commitments!,
          goals: goals!,
          budgets: budgets!,
          needsOnboarding: needsOnboarding,
        ),
      );
    }

    List<T> docs<T>(
      QuerySnapshot<Map<String, dynamic>> s,
      T Function(String, Map<String, Object?>) f,
    ) => [for (final d in s.docs) f(d.id, FirestoreCodec.decode(d.data()))];

    ctrl = StreamController<FinanceState>(
      onListen: () {
        void onErr(Object e, StackTrace st) => ctrl.addError(e, st);
        subs
          ..add(
            _user.snapshots().listen((d) {
              needsOnboarding = !d.exists;
              profile = d.exists
                  ? UserProfile.fromMap(FirestoreCodec.decode(d.data()!))
                  : const UserProfile(displayName: 'Kamu');
              emit();
            }, onError: onErr),
          )
          ..add(
            _col('accounts').snapshots().listen((s) {
              accounts = docs(s, Account.fromMap);
              emit();
            }, onError: onErr),
          )
          ..add(
            _col('transactions').snapshots().listen((s) {
              txs = docs(s, TransactionRecord.fromMap);
              emit();
            }, onError: onErr),
          )
          ..add(
            _col('commitments').snapshots().listen((s) {
              commitments = docs(s, Commitment.fromMap);
              emit();
            }, onError: onErr),
          )
          ..add(
            _col('goals').snapshots().listen((s) {
              goals = docs(s, Goal.fromMap);
              emit();
            }, onError: onErr),
          )
          ..add(
            _col('budgets').snapshots().listen((s) {
              budgets = docs(s, Budget.fromMap);
              emit();
            }, onError: onErr),
          );
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return ctrl.stream;
  }

  /// Tulis satu perubahan secara atomik (dipecah per 400 operasi agar aman
  /// dari batas 500 operasi Firestore WriteBatch pada impor PDF besar).
  Future<void> apply(FinanceChange c) async {
    if (c.isEmpty) return;
    final ops = <void Function(WriteBatch)>[];

    if (c.profile case final p?) {
      ops.add(
        (b) => b.set(
          _user,
          FirestoreCodec.encode(p.toMap()),
          SetOptions(merge: true),
        ),
      );
    }
    for (final a in c.upsertAccounts) {
      ops.add(
        (b) =>
            b.set(_col('accounts').doc(a.id), FirestoreCodec.encode(a.toMap())),
      );
    }
    for (final id in c.deleteAccountIds) {
      ops.add((b) => b.delete(_col('accounts').doc(id)));
    }
    for (final t in c.upsertTransactions) {
      ops.add(
        (b) => b.set(
          _col('transactions').doc(t.id),
          FirestoreCodec.encode(t.toMap()),
        ),
      );
    }
    for (final id in c.deleteTransactionIds) {
      ops.add((b) => b.delete(_col('transactions').doc(id)));
    }
    for (final cm in c.upsertCommitments) {
      ops.add(
        (b) => b.set(
          _col('commitments').doc(cm.id),
          FirestoreCodec.encode(cm.toMap()),
        ),
      );
    }
    for (final id in c.deleteCommitmentIds) {
      ops.add((b) => b.delete(_col('commitments').doc(id)));
    }
    for (final bItem in c.upsertBudgets) {
      ops.add(
        (b) => b.set(
          _col('budgets').doc(bItem.id),
          FirestoreCodec.encode(bItem.toMap()),
        ),
      );
    }
    for (final id in c.deleteBudgetIds) {
      ops.add((b) => b.delete(_col('budgets').doc(id)));
    }
    for (final g in c.upsertGoals) {
      ops.add(
        (b) => b.set(_col('goals').doc(g.id), FirestoreCodec.encode(g.toMap())),
      );
    }
    for (final id in c.deleteGoalIds) {
      ops.add((b) => b.delete(_col('goals').doc(id)));
    }
    final written = c.upsertAccounts.map((a) => a.id).toSet();
    for (final e in c.balanceDeltas.entries) {
      if (e.value == 0 || written.contains(e.key)) continue;
      ops.add(
        (b) => b.update(_col('accounts').doc(e.key), {
          'balance': FieldValue.increment(e.value),
        }),
      );
    }

    const chunkSize = 400;
    for (var i = 0; i < ops.length; i += chunkSize) {
      final end = (i + chunkSize < ops.length) ? i + chunkSize : ops.length;
      final batch = _db.batch();
      for (var j = i; j < end; j++) {
        ops[j](batch);
      }
      await batch.commit();
    }
  }

  /// ID dokumen baru (dibuat lokal, tanpa round-trip).
  String newId() => _col('transactions').doc().id;

  /// Hapus seluruh data user (`users/{uid}/**` termasuk dokumen profil akar)
  /// agar akun kembali bersih 100% dari nol (masuk kembali ke Onboarding).
  Future<void> deleteAllUserData() async {
    const subcollections = [
      'accounts',
      'transactions',
      'commitments',
      'budgets',
      'goals',
      'categories',
      'monthly_summaries',
      'settings',
      'app_data',
    ];
    final refs = <DocumentReference<Map<String, dynamic>>>[];
    for (final name in subcollections) {
      final snap = await _col(name).get();
      for (final doc in snap.docs) {
        refs.add(doc.reference);
      }
    }
    refs.add(_user);

    // Firestore membatasi maksimal 500 operasi per WriteBatch.
    const chunkSize = 400;
    for (var i = 0; i < refs.length; i += chunkSize) {
      final end = (i + chunkSize < refs.length) ? i + chunkSize : refs.length;
      final batch = _db.batch();
      for (var j = i; j < end; j++) {
        batch.delete(refs[j]);
      }
      await batch.commit();
    }
  }
}
