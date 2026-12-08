import 'dart:convert';

import 'package:akarsaku/features/insights/domain/analytics_service.dart';
import 'package:akarsaku/features/insights/domain/encrypted_backup_service.dart';
import 'package:akarsaku/features/insights/domain/leak_detector_service.dart';
import 'package:akarsaku/features/insights/domain/report_export_service.dart';
import 'package:akarsaku/shared/data/finance_state.dart';
import 'package:akarsaku/shared/models/account.dart';
import 'package:akarsaku/shared/models/transaction.dart';
import 'package:akarsaku/shared/models/user_profile.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 8, 23, 15);
  final sampleState = FinanceState(
    profile: const UserProfile(displayName: 'Filbert'),
    accounts: const [
      Account(
        id: 'acc-1',
        name: 'BCA',
        type: AccountType.bank,
        balance: 10000000,
      ),
    ],
    transactions: [
      TransactionRecord(
        id: 't1',
        accountId: 'acc-1',
        type: TxType.income,
        amount: 12000000,
        currency: 'IDR',
        categoryId: 'salary',
        title: 'Gaji',
        date: DateTime(2026, 12, 1, 9),
      ),
      for (var i = 0; i < 4; i++)
        TransactionRecord(
          id: 'coffee-$i',
          accountId: 'acc-1',
          type: TxType.expense,
          amount: 45000,
          currency: 'IDR',
          categoryId: 'coffee',
          title: 'Kopi Susu',
          date: DateTime(2026, 12, 2 + i, 23, 0),
          mood: 'stress',
        ),
      TransactionRecord(
        id: 'sub-prev',
        accountId: 'acc-1',
        type: TxType.expense,
        amount: 100000,
        currency: 'IDR',
        categoryId: 'entertainment',
        title: 'Streaming Plus',
        date: DateTime(2026, 11, 5, 10),
      ),
      TransactionRecord(
        id: 'sub-now',
        accountId: 'acc-1',
        type: TxType.expense,
        amount: 135000,
        currency: 'IDR',
        categoryId: 'entertainment',
        title: 'Streaming Plus',
        date: DateTime(2026, 12, 5, 10),
      ),
    ],
    commitments: const [],
    goals: const [],
    budgets: const [],
  );

  test('AnalyticsService menghitung cashflow 6 bulan dan heatmap 30 hari', () {
    final res = AnalyticsService.compute(
      accounts: sampleState.accounts,
      transactions: sampleState.transactions,
      anchorNow: now,
    );
    expect(res.income, 12000000);
    expect(res.expense, 315000);
    expect(res.cashflow6Months.length, 6);
    expect(res.heatmap30Days.length, 30);
    expect(res.heatmap30Days.any((d) => d.intensity > 0), isTrue);
  });

  test('LeakDetectorService mendeteksi Latte Factor, kenaikan langganan, dan skenario pangkas', () {
    final report = LeakDetectorService.analyze(
      transactions: sampleState.transactions,
      now: now,
    );
    expect(report.latteFactors.length, 1);
    expect(report.latteFactors.first.categoryId, 'coffee');
    expect(report.latteFactors.first.monthlyTotal, 180000);
    expect(report.subscriptionHikes.length, 1);
    expect(report.subscriptionHikes.first.increaseAmount, 35000);
    expect(report.lateNightMood.lateNightCount, 4);
    expect(report.lateNightMood.impulsiveMoodCount, 4);

    final cut = report.simulateCut(20);
    expect(cut.monthlySaved, (315000 * 20) ~/ 100);
    expect(cut.yearlySaved, cut.monthlySaved * 12);
  });

  test('ReportExportService menghasilkan PDF valid & CSV RFC-4180', () async {
    final pdf = await ReportExportService.generateMonthlyPdf(
      state: sampleState,
      year: 2026,
      month: 12,
      privacyMode: false,
    );
    expect(pdf.length, greaterThan(500));
    expect(ascii.decode(pdf.sublist(0, 5)), '%PDF-');

    final csv = ReportExportService.generateCsv(sampleState.transactions);
    expect(csv, contains('Tanggal,Judul,Tipe,Kategori,Nominal,MataUang'));
    expect(csv, contains('Streaming Plus'));
  });

  test(
    'EncryptedBackupService AES-256-GCM round-trip dan tolak passphrase salah',
    () async {
      final envelope = await EncryptedBackupService.encrypt(
        state: sampleState,
        passphrase: 'rahasia-akarsaku-2026',
        iterations: 1000, // cepat untuk unit test
      );
      expect(envelope, contains('AES-256-GCM'));
      expect(envelope, isNot(contains('Filbert')));

      final restored = await EncryptedBackupService.decrypt(
        encodedEnvelope: envelope,
        passphrase: 'rahasia-akarsaku-2026',
      );
      expect(restored.profile.displayName, 'Filbert');
      expect(restored.accounts.single.balance, 10000000);
      expect(restored.transactions.length, sampleState.transactions.length);

      expect(
        () => EncryptedBackupService.decrypt(
          encodedEnvelope: envelope,
          passphrase: 'passphrase-salah',
        ),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    },
  );
}
