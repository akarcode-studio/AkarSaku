import 'package:akarsaku/shared/data/finance_change.dart';
import 'package:akarsaku/shared/data/firestore_finance_store.dart';
import 'package:akarsaku/shared/models/account.dart';
import 'package:akarsaku/shared/models/commitment.dart';
import 'package:akarsaku/shared/models/transaction.dart';
import 'package:akarsaku/shared/models/user_profile.dart';
import 'package:akarsaku/shared/providers/auth_providers.dart';
import 'package:akarsaku/shared/providers/finance_providers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 5, 10);

Account _bank({String id = 'a1', int balance = 1000000}) => Account(
  id: id,
  name: 'BCA Utama',
  type: AccountType.bank,
  balance: balance,
  bankCode: 'BCA',
);

TransactionRecord _tx(String id, int amount, {String acc = 'a1'}) =>
    TransactionRecord(
      id: id,
      accountId: acc,
      type: TxType.expense,
      amount: amount,
      currency: 'IDR',
      categoryId: 'food',
      title: 'Makan',
      date: _now,
    );

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('FirestoreFinanceStore', () {
    late FakeFirebaseFirestore db;
    late FirestoreFinanceStore store;

    setUp(() {
      db = FakeFirebaseFirestore();
      store = FirestoreFinanceStore(db, 'u1');
    });

    test('apply menulis ke users/{uid}/** + saldo via increment', () async {
      await store.apply(FinanceChange(upsertAccounts: [_bank()]));
      await store.apply(
        FinanceChange(
          upsertTransactions: [_tx('t1', 25000)],
          balanceDeltas: const {'a1': -25000},
        ),
      );
      final acc = await db.doc('users/u1/accounts/a1').get();
      expect(acc.data()!['balance'], 975000);
      expect(
        acc.data()!.containsKey('maskedNumber'),
        isFalse,
        reason: 'null tidak ditulis',
      );
      final tx = await db.doc('users/u1/transactions/t1').get();
      expect(tx.data()!['date'], isA<Timestamp>());
      expect(tx.data()!['amount'], 25000);
      // Isolasi: tidak ada yang tertulis di luar uid.
      expect((await db.collection('accounts').get()).docs, isEmpty);
    });

    test('watch memancarkan FinanceState gabungan', () async {
      await store.apply(
        FinanceChange(
          upsertAccounts: [_bank()],
          upsertTransactions: [_tx('t1', 5000)],
          upsertCommitments: [
            Commitment(
              id: 'c1',
              title: 'Netflix',
              type: CommitmentType.bill,
              amount: 54000,
              frequency: Frequency.monthly,
              nextDueDate: _now,
            ),
          ],
          profile: const UserProfile(
            displayName: 'Dina',
            incomeType: IncomeType.mixed,
            paydayDate: 28,
          ),
        ),
      );
      final s = await store.watch().first;
      expect(s.profile.displayName, 'Dina');
      expect(s.profile.incomeType, IncomeType.mixed);
      expect(s.profile.paydayDate, 28);
      expect(s.accounts.single.bankCode, 'BCA');
      expect(s.transactions.single.date, _now);
      expect(s.commitments.single.title, 'Netflix');
      expect(s.goals, isEmpty);
      expect(s.budgets, isEmpty);
    });

    test('user baru tanpa dokumen → state kosong', () async {
      final s = await store.watch().first;
      expect(s.accounts, isEmpty);
      expect(s.profile.displayName, 'Kamu');
    });
  });

  group('FinanceNotifier mode Firebase', () {
    late FakeFirebaseFirestore db;
    late ProviderContainer c;

    setUp(() async {
      db = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'a@b.co', displayName: 'Dina'),
      );
      c = ProviderContainer(
        overrides: [
          firebaseEnabledProvider.overrideWithValue(true),
          firebaseAuthProvider.overrideWithValue(auth),
          firestoreProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(() => _now),
        ],
      );
      addTearDown(c.dispose);
      c.listen(financeProvider, (_, _) {});
      // Tunggu user login terbaca.
      await c.read(authUserProvider.future);
      await _settle();
    });

    test('mulai kosong (bukan data demo)', () {
      expect(c.read(financeProvider).accounts, isEmpty);
    });

    test('tambah akun + transaksi tersimpan & tersinkron', () async {
      final n = c.read(financeProvider.notifier);
      await n.addAccount(_bank(id: n.newId()));
      await _settle();
      final acc = c.read(financeProvider).accounts.single;
      await n.addTransaction(_tx(n.newId(), 30000, acc: acc.id));
      await _settle();

      final snap = await db.doc('users/u1/accounts/${acc.id}').get();
      expect(snap.data()!['balance'], 970000);
      final s = c.read(financeProvider);
      expect(s.accounts.single.balance, 970000);
      expect(s.transactions, hasLength(1));
    });

    test('transfer menulis 2 transaksi berpasangan + 2 delta saldo', () async {
      final n = c.read(financeProvider.notifier);
      await n.addAccount(_bank(id: 'a1'));
      await n.addAccount(
        const Account(
          id: 'a2',
          name: 'GoPay',
          type: AccountType.ewallet,
          balance: 0,
        ),
      );
      await n.addTransaction(
        TransactionRecord(
          id: 'tr1',
          accountId: 'a1',
          type: TxType.transfer,
          amount: 100000,
          currency: 'IDR',
          categoryId: 'transfer',
          title: 'Top up',
          date: _now,
        ),
        toAccountId: 'a2',
      );
      await _settle();
      final a1 = await db.doc('users/u1/accounts/a1').get();
      final a2 = await db.doc('users/u1/accounts/a2').get();
      expect(a1.data()!['balance'], 900000);
      expect(a2.data()!['balance'], 100000);
      final txs = await db.collection('users/u1/transactions').get();
      expect(txs.docs, hasLength(2));
      final out = txs.docs.firstWhere((d) => d.id == 'tr1').data();
      expect(out['pairedTransferId'], isNotNull);
    });

    test('updateProfile tersimpan di dokumen user', () async {
      await c
          .read(financeProvider.notifier)
          .updateProfile(const UserProfile(displayName: 'Dina', paydayDate: 1));
      final d = await db.doc('users/u1').get();
      expect(d.data()!['paydayDate'], 1);
    });

    test(
      'resetAllData menghapus seluruh dokumen users/{uid}/** dari 0',
      () async {
        final n = c.read(financeProvider.notifier);
        await n.updateProfile(
          const UserProfile(displayName: 'Dina', paydayDate: 25),
        );
        await n.addAccount(_bank(id: 'a1', balance: 500000));
        await n.addTransaction(_tx('t1', 50000));
        await _settle();

        expect(
          (await db.collection('users/u1/accounts').get()).docs,
          isNotEmpty,
        );
        expect(
          (await db.collection('users/u1/transactions').get()).docs,
          isNotEmpty,
        );

        await n.resetAllData();
        await _settle();

        expect((await db.doc('users/u1').get()).exists, isFalse);
        expect((await db.collection('users/u1/accounts').get()).docs, isEmpty);
        expect(
          (await db.collection('users/u1/transactions').get()).docs,
          isEmpty,
        );
        final after = c.read(financeProvider);
        expect(after.accounts, isEmpty);
        expect(after.transactions, isEmpty);
        expect(after.needsOnboarding, isTrue);
      },
    );
  });

  test('mode lokal (tanpa Firebase) mulai kosong, tanpa data contoh', () {
    final c = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(() => _now)],
    );
    addTearDown(c.dispose);
    final s = c.read(financeProvider);
    expect(s.accounts, isEmpty);
    expect(s.transactions, isEmpty);
    expect(s.commitments, isEmpty);
    expect(s.needsOnboarding, isFalse);
  });
}
