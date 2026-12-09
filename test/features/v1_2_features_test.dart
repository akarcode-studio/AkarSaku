import 'package:akarsaku/features/capture/import/staging.dart';
import 'package:akarsaku/features/capture/import/statement_fingerprint.dart';
import 'package:akarsaku/features/capture/import/statement_models.dart';
import 'package:akarsaku/features/today/domain/daily_allowance_service.dart';
import 'package:akarsaku/features/wallet/domain/split_bill_provider.dart';
import 'package:akarsaku/shared/data/default_categories.dart';
import 'package:akarsaku/shared/models/account.dart';
import 'package:akarsaku/shared/models/category.dart';
import 'package:akarsaku/shared/models/transaction.dart';
import 'package:akarsaku/shared/providers/customization_provider.dart';
import 'package:akarsaku/shared/providers/finance_providers.dart';
import 'package:akarsaku/shared/providers/preferences_provider.dart';
import 'package:akarsaku/shared/services/home_widget_sync_service.dart';
import 'package:akarsaku/shared/services/receipt_attachment_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'StatementFingerprint mendeteksi e-statement yang sudah pernah diimpor',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final statement = ParsedStatement(
        bank: BankCode.bca,
        accountNumberMasked: '•••• 1234',
        periodStart: DateTime(2026, 9, 1),
        periodEnd: DateTime(2026, 9, 30),
        openingBalanceCents: 50000000,
        closingBalanceCents: 2000000,
        rows: [
          ParsedRow(
            date: DateTime(2026, 9, 10),
            description: 'BI-FAST DB BIF TRANSFER',
            amountCents: 48000000,
            isCredit: false,
          ),
        ],
      );

      expect(StatementFingerprint.findExisting(prefs, statement), isNull);
      await StatementFingerprint.recordImported(
        prefs: prefs,
        statement: statement,
        now: DateTime(2026, 12, 9),
      );
      final found = StatementFingerprint.findExisting(prefs, statement);
      expect(found, isNotNull);
      expect(found!.bankLabel, 'BCA');
    },
  );

  test('Impor ulang PDF yang sama menandai baris Sudah Ada (included: false) & Anchor Balance akurat', () {
    final statement = ParsedStatement(
      bank: BankCode.bca,
      periodStart: DateTime(2026, 9, 1),
      periodEnd: DateTime(2026, 9, 30),
      openingBalanceCents: 50000000,
      closingBalanceCents: 152000000,
      rows: [
        ParsedRow(
          date: DateTime(2026, 9, 27),
          description: 'BI-FAST CR BIF TRANSFER DR 535 FILBERT',
          amountCents: 100000000,
          isCredit: true,
        ),
        ParsedRow(
          date: DateTime(2026, 9, 28),
          description: 'TRSF E-BANKING CR 2709',
          amountCents: 2000000,
          isCredit: true,
        ),
      ],
    );

    // Impor pertama: deteksi nama pemilik Filbert → transfer.
    final first = StagingBuilder.build(
      statement: statement,
      accountId: 'acc-bca',
      existing: const [],
      ownerName: 'Filbert',
    );
    expect(first.items[0].categoryId, 'transfer');
    expect(first.items[0].status, StagingStatus.baru);

    var seq = 0;
    final committed = StagingBuilder.toCommit(
      first,
      idGen: () => 'tx-${seq++}',
    );
    expect(committed.newTransactions.length, 2);
    expect(committed.newTransactions.first.type, TxType.transfer);

    // Impor kedua untuk PDF yang sama: semua baris ditandai Sudah Ada & dilewati!
    final second = StagingBuilder.build(
      statement: statement,
      accountId: 'acc-bca',
      existing: committed.newTransactions,
      ownerName: 'Filbert',
    );
    expect(
      second.items.every((i) => i.status == StagingStatus.alreadyImported),
      isTrue,
    );
    expect(second.items.every((i) => !i.included), isTrue);
    final secondCommit = StagingBuilder.toCommit(
      second,
      idGen: () => 'tx-${seq++}',
    );
    expect(secondCommit.newTransactions, isEmpty);
    expect(secondCommit.balanceDelta, 0);

    // Anchor balance: rekening dengan saldo manual keliru langsung dijangkar ke closingRupiah PDF.
    const existingAcc = Account(
      id: 'acc-bca',
      name: 'BCA',
      type: AccountType.bank,
      balance: 20000,
    );
    final mode = first.defaultBalanceMode(
      existingAccount: existingAcc,
      isNewAccount: false,
    );
    expect(mode, BalanceApplyMode.anchorToClosing);
    expect(
      first.computeResultingBalance(
        currentBalance: existingAcc.balance,
        existingTransactions: const [],
        mode: mode,
      ),
      1520000,
    );

    // Backfill historis (periode lebih lama dari lastStatementEndDate) → saldo tidak berubah!
    final newerAcc = existingAcc.copyWith(
      balance: 5000000,
      lastStatementEndDate: DateTime(2026, 11, 30),
    );
    expect(first.isHistoricalFor(newerAcc), isTrue);
    expect(
      first.defaultBalanceMode(existingAccount: newerAcc, isNewAccount: false),
      BalanceApplyMode.historicalNoChange,
    );
  });

  test('CustomizationNotifier mengelola kategori custom, bahasa EN, dan target rasio', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(customizationProvider.notifier);
    await notifier.setLocale(AppLocale.en);
    await notifier.setAccent(AccentPalette.sapphire);
    await notifier.setTargetRatio(
      const TargetBudgetRatio(needsPct: 60, wantsPct: 20, savingsPct: 20),
    );
    await notifier.addCustomCategory(
      name: 'Padel Club',
      iconKey: 'game',
      group: SpendingGroup.wants,
    );

    final state = container.read(customizationProvider);
    expect(state.locale, AppLocale.en);
    expect(state.accent, AccentPalette.sapphire);
    expect(state.targetRatio.needsPct, 60);
    expect(state.customCategories.length, 1);

    final customId = state.customCategories.single.id;
    expect(categoryById(customId).name, 'Padel Club');
    expect(expenseCategoryIds, contains(customId));
  });

  test(
    'SplitBillNotifier membagi rata presisi bulat & mencatat pelunasan teman',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      await container
          .read(financeProvider.notifier)
          .addAccount(
            const Account(
              id: 'acc-1',
              name: 'BCA',
              type: AccountType.bank,
              balance: 1000000,
            ),
          );

      await container
          .read(splitBillProvider.notifier)
          .createEqualSplit(
            title: 'Makan Malam',
            totalAmount: 100000,
            accountId: 'acc-1',
            friendNames: ['Budi', 'Sari'],
          );

      final bill = container.read(splitBillProvider).single;
      // 100.000 dibagi 3: teman masing-masing 33.333, bagian saya 33.334 → total 100.000!
      expect(
        bill.myShare + bill.participants.fold<int>(0, (s, p) => s + p.amount),
        100000,
      );
      expect(bill.unpaidReceivable, 66666);
      expect(
        container.read(financeProvider).accountById('acc-1')!.balance,
        900000,
      );

      await container
          .read(splitBillProvider.notifier)
          .markParticipantPaid(billId: bill.id, participantIndex: 0);
      expect(container.read(splitBillProvider).single.unpaidReceivable, 33333);
      expect(
        container.read(financeProvider).accountById('acc-1')!.balance,
        933333,
      );
    },
  );

  test('Receipt amount hint & HomeWidgetSyncService mematuhi Privacy Mode', () {
    expect(
      ReceiptAttachmentNotifier.extractAmountHint('TOTAL Rp 145.500'),
      145500,
    );

    final allowance = DailyAllowance(
      amount: 150000,
      freeBalance: 3000000,
      liquidBalance: 3000000,
      goalAllocation: 0,
      creditCardDue: 0,
      commitmentsDue: 0,
      daysUntilPayday: 18,
      reserveBps: 1000,
      nextPayday: DateTime(2026, 12, 25),
    );

    final visible = HomeWidgetSyncService.buildPayload(
      allowance: allowance,
      privacyMode: false,
      hasAccounts: true,
    );
    expect(visible['amountText'], 'Rp 150.000');

    final masked = HomeWidgetSyncService.buildPayload(
      allowance: allowance,
      privacyMode: true,
      hasAccounts: true,
    );
    expect(masked['amountText'], 'Rp ••••••');
  });
}
