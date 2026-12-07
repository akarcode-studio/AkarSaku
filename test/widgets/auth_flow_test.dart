import 'package:akarsaku/shared/providers/auth_providers.dart';
import 'package:akarsaku/shared/providers/finance_providers.dart';
import 'package:akarsaku/shared/widgets/floating_capsule_nav_bar.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  late FakeFirebaseFirestore db;

  List firebase(MockFirebaseAuth auth) => [
    firebaseEnabledProvider.overrideWithValue(true),
    firebaseAuthProvider.overrideWithValue(auth),
    firestoreProvider.overrideWithValue(db),
  ];

  setUp(() => db = FakeFirebaseFirestore());

  testWidgets('belum login → layar Masuk; daftar → onboarding', (tester) async {
    final auth = MockFirebaseAuth();
    await pumpApp(tester, overrides: firebase(auth));
    expect(find.text('Masuk untuk lanjut mengatur uangmu.'), findsOneWidget);
    expect(find.byType(FloatingCapsuleNavBar), findsNothing);

    // Validasi form.
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pump();
    expect(find.text('Email tidak valid'), findsOneWidget);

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

    expect(tester.takeException(), isNull);
    // User baru → onboarding profil dulu.
    expect(find.text('Kenalan dulu, yuk'), findsOneWidget);
  });

  testWidgets(
    'user baru: Dompet kosong → Tambah akun → tersimpan di Firestore',
    (tester) async {
      final auth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'u1', email: 'dina@contoh.id'),
      );
      await db.doc('users/u1').set({'displayName': 'Dina'});
      final c = await pumpApp(tester, overrides: firebase(auth));
      expect(c.read(financeProvider).accounts, isEmpty);

      await tester.tap(find.text('Dompet'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah akun'), findsOneWidget);
      await tester.ensureVisible(find.text('Tambah akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tambah akun'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('acc-name')), 'BCA Utama');
      await tester.enterText(find.byKey(const Key('acc-balance')), '2500000');
      await tester.ensureVisible(find.byKey(const Key('acc-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('acc-save')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final docs = await db.collection('users/u1/accounts').get();
      expect(docs.docs, hasLength(1));
      expect(docs.docs.single.data()['balance'], 2500000);
      expect(docs.docs.single.data()['name'], 'BCA Utama');
      expect(find.text('BCA Utama'), findsWidgets);
    },
  );

  testWidgets('Keluar dari Pengaturan → kembali ke layar Masuk', (
    tester,
  ) async {
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'dina@contoh.id'),
    );
    await db.doc('users/u1').set({'displayName': 'Dina'});
    await pumpApp(tester, overrides: firebase(auth));
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('sign-out')), 200);
    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Masuk untuk lanjut mengatur uangmu.'), findsOneWidget);
  });
}
