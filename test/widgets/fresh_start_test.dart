import 'dart:io';
import 'dart:typed_data';

import 'package:akarsaku/features/capture/import/import_target.dart';
import 'package:akarsaku/features/capture/import/parsers/bca_parser.dart';
import 'package:akarsaku/shared/providers/auth_providers.dart';
import 'package:akarsaku/shared/providers/finance_providers.dart';
import 'package:akarsaku/shared/widgets/floating_capsule_nav_bar.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// Alur user baru end-to-end tanpa data contoh:
/// daftar → onboarding → Hari Ini kosong → impor PDF → rekening otomatis.
void main() {
  final bcaText = File('test/fixtures/statements/bca.txt').readAsStringSync();

  testWidgets('daftar → onboarding → impor e-statement BCA ke rekening baru', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    final auth = MockFirebaseAuth();
    final c = await pumpApp(
      tester,
      seed: false,
      overrides: [
        firebaseEnabledProvider.overrideWithValue(true),
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(db),
        statementFilePickerProvider.overrideWithValue(
          () async =>
              PickedStatementFile(Uint8List.fromList(bcaText.codeUnits), 'csv'),
        ),
      ],
    );

    // 1. Daftar.
    await tester.tap(find.byKey(const Key('auth-toggle')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('auth-name')), 'Dina');
    await tester.enterText(
      find.byKey(const Key('auth-email')),
      'dina@contoh.id',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password')),
      'rahasia123',
    );
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();

    // 2. Onboarding profil (user baru belum punya dokumen profil).
    expect(find.text('Kenalan dulu, yuk'), findsOneWidget);
    expect(find.byType(FloatingCapsuleNavBar), findsNothing);
    await tester.enterText(find.byKey(const Key('onb-name')), 'Dina');
    await tester.tap(find.text('Campuran'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('onb-save')));
    await tester.pumpAndSettle();

    final uid = auth.currentUser!.uid;
    final profile = await db.doc('users/$uid').get();
    expect(profile.data()!['displayName'], 'Dina');
    expect(profile.data()!['incomeType'], 'mixed');

    // 3. Hari Ini: kosong, tanpa data contoh, ada panduan mulai.
    expect(tester.takeException(), isNull);
    expect(find.byType(FloatingCapsuleNavBar), findsOneWidget);
    expect(find.text('Halo, Dina'), findsOneWidget);
    expect(find.text('Mulai pakai AkarSaku'), findsOneWidget);
    expect(c.read(financeProvider).accounts, isEmpty);
    expect(c.read(financeProvider).transactions, isEmpty);

    // 4. Impor PDF dari panduan → rekening BCA dibuat otomatis.
    await tester.tap(find.byKey(const Key('start-import')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pick-statement')));
    await tester.pumpAndSettle();
    expect(find.text('Tinjau Impor'), findsOneWidget);
    expect(find.textContaining('(rekening baru)'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('commit-staging')));
    await tester.pumpAndSettle();

    final st = BcaParser().parse(bcaText);
    final closing = (st.closingBalanceCents + 50) ~/ 100;
    final s = c.read(financeProvider);
    expect(s.accounts, hasLength(1));
    final acc = s.accounts.single;
    expect(acc.bankCode, 'BCA');
    expect(acc.maskedNumber, '•••• 7890');
    expect((acc.balance - closing).abs(), lessThanOrEqualTo(st.rows.length));
    expect(s.transactions, isNotEmpty);
    expect(s.transactions.every((t) => t.isVerifiedByPdf), isTrue);

    final accDocs = await db.collection('users/$uid/accounts').get();
    expect(accDocs.docs.single.data()['balance'], acc.balance);
    final txDocs = await db.collection('users/$uid/transactions').get();
    expect(txDocs.docs, hasLength(s.transactions.length));
    expect(find.text('Mulai pakai AkarSaku'), findsNothing);
  });

  testWidgets('user lama (profil sudah ada) langsung ke Hari Ini', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    await db.doc('users/u1').set({'displayName': 'Budi', 'paydayDate': 1});
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'budi@contoh.id'),
    );
    await pumpApp(
      tester,
      seed: false,
      overrides: [
        firebaseEnabledProvider.overrideWithValue(true),
        firebaseAuthProvider.overrideWithValue(auth),
        firestoreProvider.overrideWithValue(db),
      ],
    );
    expect(find.text('Kenalan dulu, yuk'), findsNothing);
    expect(find.text('Halo, Budi'), findsOneWidget);
  });
}
