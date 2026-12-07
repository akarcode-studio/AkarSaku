import 'dart:typed_data';

import 'package:akarsaku/features/capture/import/import_target.dart';
import 'package:akarsaku/features/capture/import/parser_registry_provider.dart';
import 'package:akarsaku/features/capture/import/statement_models.dart';
import 'package:akarsaku/features/capture/import/statement_parser.dart';
import 'package:akarsaku/core/theme/app_tokens.dart';
import 'package:akarsaku/shared/models/account.dart';
import 'package:akarsaku/shared/models/transaction.dart';
import 'package:akarsaku/shared/providers/finance_providers.dart';
import 'package:akarsaku/shared/providers/preferences_provider.dart';
import 'package:akarsaku/shared/widgets/frosted_hero_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';
import '../support/sample_statement.dart';

void main() {
  testWidgets('Hari Ini tampil di 360px tanpa overflow + Jatah Harian benar', (
    tester,
  ) async {
    final c = await pumpApp(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Jatah Harian'), findsOneWidget);
    expect(find.text('Kartu Terbaik'), findsOneWidget);
    expect(find.text('Tagihan Terdekat'), findsOneWidget);
    final a = c.read(dailyAllowanceProvider);
    expect(a.amount, greaterThan(0));
    final hero = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('hero-allowance')),
        matching: find.byType(Text),
      ),
    );
    expect(hero.data, isNot(contains('•')));
  });

  testWidgets('Blur hanya di Hero, nav kapsul (dan sheet)', (tester) async {
    await pumpApp(tester);
    // Hero + nav bar = 2 BackdropFilter di layar Hari Ini.
    expect(find.byType(BackdropFilter), findsNWidgets(2));
    expect(find.byType(FrostedHeroCard), findsOneWidget);
  });

  testWidgets(
    'toggle Privacy Mode 1-tap menyamarkan semua nominal & tersimpan',
    (tester) async {
      final c = await pumpApp(tester);
      await tester.tap(find.byKey(const Key('privacy-toggle')));
      await tester.pumpAndSettle();
      expect(find.textContaining(RegExp(r'Rp \d')), findsNothing);
      expect(find.text('Rp ••••••'), findsWidgets);
      expect(
        c.read(sharedPreferencesProvider).getBool(PrefKeys.privacyMode),
        isTrue,
      );
    },
  );

  testWidgets('navigasi 4 tab', (tester) async {
    await pumpApp(tester);
    for (final (label, title) in [
      ('Dompet', 'Net Worth'),
      ('Komitmen', 'Tagihan & Cicilan (6 bulan)'),
      ('Bedah', 'Kategori Terbesar'),
      ('Hari Ini', 'Jatah Harian'),
    ]) {
      await tester.tap(
        find.descendant(of: find.byType(Row), matching: find.text(label)).last,
      );
      await tester.pumpAndSettle();
      expect(find.text(title), findsWidgets, reason: label);
      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets('Catat Cepat: FAB → keypad → simpan mengurangi saldo', (
    tester,
  ) async {
    final c = await pumpApp(tester);
    final before = c.read(financeProvider);
    final lastAcc = c.read(lastUsedAccountProvider)!;
    final balBefore = before.accountById(lastAcc)!.balance;

    await tester.tap(find.byKey(const Key('capsule-fab')));
    await tester.pumpAndSettle();
    expect(find.text('Catat Cepat'), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final k in [
      'key-2',
      'key-5',
      'key-000',
      'key-plus',
      'key-5',
      'key-000',
    ]) {
      await tester.tap(find.byKey(Key(k)));
      await tester.pump();
    }
    expect(find.text('Rp 30.000'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save-quick-entry')));
    await tester.pumpAndSettle();

    final after = c.read(financeProvider);
    expect(after.transactions.length, before.transactions.length + 1);
    expect(after.accountById(lastAcc)!.balance, balBefore - 30000);
    expect(find.text('Transaksi tersimpan'), findsOneWidget);
  });

  testWidgets('Catat Cepat: transfer antar rekening membuat pasangan', (
    tester,
  ) async {
    final c = await pumpApp(tester);
    await tester.tap(find.byKey(const Key('capsule-fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    final from = c.read(lastUsedAccountProvider)!;
    final s0 = c.read(financeProvider);
    // pilih rekening tujuan pertama yang bukan sumber: "Tunai" (urutan 3) bisa di luar layar; pilih BCA/Jago
    final target = s0.sortedAccounts.firstWhere(
      (a) => a.id != from && a.type == AccountType.bank,
    );
    await tester.tap(find.widgetWithText(ChoiceChip, target.name).last);
    await tester.pump();
    for (final k in ['key-1', 'key-000']) {
      await tester.tap(find.byKey(Key(k)));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('save-quick-entry')));
    await tester.pumpAndSettle();
    final s1 = c.read(financeProvider);
    expect(s1.transactions.length, s0.transactions.length + 2);
    expect(s1.accountById(from)!.balance, s0.accountById(from)!.balance - 1000);
    expect(
      s1.accountById(target.id)!.balance,
      s0.accountById(target.id)!.balance + 1000,
    );
    final pair = s1.transactions
        .where((t) => t.pairedTransferId != null)
        .toList();
    expect(pair, hasLength(2));
  });

  testWidgets('Impor PDF: contoh mutasi → Staging Review → simpan', (
    tester,
  ) async {
    final c = await pumpApp(
      tester,
      overrides: [
        statementFilePickerProvider.overrideWithValue(
          () async => PickedStatementFile(Uint8List(0), 'csv'),
        ),
        parserRegistryProvider.overrideWithValue(
          _FixedRegistry(sampleJagoStatement(fixedNow)),
        ),
      ],
    );
    await tester.tap(find.byKey(const Key('capsule-fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Impor PDF'));
    await tester.pumpAndSettle();
    // "Otomatis sesuai bank" → cocok ke rekening Jago (bankCode JAGO).
    await tester.tap(find.byKey(const Key('pick-statement')));
    await tester.pumpAndSettle();
    expect(find.text('Tinjau Impor'), findsOneWidget);
    expect(find.text('Saldo Awal'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // GOJEK 54.000 kemarin di Jago sudah dicatat manual → Merge.
    expect(find.text('Merge · 1'), findsOneWidget);
    final before = c.read(financeProvider);
    await tester.tap(find.byKey(const Key('commit-staging')));
    await tester.pumpAndSettle();
    final after = c.read(financeProvider);
    // 5 baris − 1 merge = 4 transaksi baru.
    expect(after.transactions.length, before.transactions.length + 4);
    expect(
      after.transactions.firstWhere((t) => t.id == 't4').isVerifiedByPdf,
      isTrue,
    );
  });

  testWidgets('tema gelap & preset ambien Aurora tanpa error', (tester) async {
    await pumpApp(
      tester,
      prefs: {PrefKeys.themeMode: 'dark', PrefKeys.ambientPreset: 'aurora'},
    );
    expect(tester.takeException(), isNull);
    final ctx = tester.element(find.text('Jatah Harian'));
    expect(ctx.tokens.bgCanvas, AppTokens.darkCanvas);
  });

  testWidgets('Pengaturan: ubah jenis penghasilan mengubah Jatah Harian', (
    tester,
  ) async {
    final c = await pumpApp(tester);
    final before = c.read(dailyAllowanceProvider).amount;
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tetap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tidak Tentu').last);
    await tester.pumpAndSettle();
    expect(c.read(dailyAllowanceProvider).amount, lessThan(before));
  });

  testWidgets('nominal miliaran di semua tab tetap muat 360px (light & dark)', (
    tester,
  ) async {
    for (final mode in ['light', 'dark']) {
      final c = await pumpApp(tester, prefs: {PrefKeys.themeMode: mode});
      final n = c.read(financeProvider.notifier);
      n.addTransaction(
        TransactionRecord(
          id: 'big-$mode',
          accountId: 'bca',
          type: TxType.income,
          amount: 9999999999,
          categoryId: 'salary',
          title: 'Bonus sangat besar sekali untuk uji tata letak',
          date: fixedNow,
        ),
      );
      await tester.pumpAndSettle();
      for (final label in ['Dompet', 'Komitmen', 'Bedah', 'Hari Ini']) {
        await tester.tap(
          find
              .descendant(of: find.byType(Row), matching: find.text(label))
              .last,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$mode/$label');
      }
    }
  });

  testWidgets('Privacy Mode berlaku di semua tab', (tester) async {
    await pumpApp(tester, prefs: {PrefKeys.privacyMode: true});
    for (final label in ['Dompet', 'Komitmen', 'Bedah', 'Hari Ini']) {
      await tester.tap(
        find.descendant(of: find.byType(Row), matching: find.text(label)).last,
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining(RegExp(r'Rp \d')),
        findsNothing,
        reason: label,
      );
    }
  });
}

class _FixedRegistry extends StatementParserRegistry {
  _FixedRegistry(this.statement);
  final ParsedStatement statement;
  @override
  ParsedStatement parse(String text) => statement;
}
