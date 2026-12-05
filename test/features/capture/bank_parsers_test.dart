import 'dart:io';

import 'package:akarsaku/features/capture/import/balance_validator.dart';
import 'package:akarsaku/features/capture/import/bank_detector.dart';
import 'package:akarsaku/features/capture/import/parsers/bca_parser.dart';
import 'package:akarsaku/features/capture/import/parsers/bri_parser.dart';
import 'package:akarsaku/features/capture/import/parsers/jago_parser.dart';
import 'package:akarsaku/features/capture/import/parsers/parse_utils.dart';
import 'package:akarsaku/features/capture/import/staging.dart';
import 'package:akarsaku/features/capture/import/statement_models.dart';
import 'package:akarsaku/features/capture/import/statement_parser.dart';
import 'package:flutter_test/flutter_test.dart';

String fixture(String name) =>
    File('test/fixtures/statements/$name').readAsStringSync();

void main() {
  group('ParseUtils', () {
    test('format Inggris & Indonesia ke sen', () {
      expect(ParseUtils.enCents('2,000,000.00'), 200000000);
      expect(ParseUtils.enCents('72,172.70'), 7217270);
      expect(ParseUtils.enCents('-1,234.5'), -123450);
      expect(ParseUtils.idCents('2.378.680,08'), 237868008);
      expect(ParseUtils.idCents('+0,04'), 4);
      expect(ParseUtils.idCents('-300.000,00'), -30000000);
      expect(ParseUtils.idCents('0'), 0);
    });
    test('mask rekening', () {
      expect(ParseUtils.maskAccount('1234567890'), '•••• 7890');
    });
  });

  group('BankDetector dengan teks fixture', () {
    test('mengenali tiap format', () {
      expect(BankDetector.detect(fixture('bca.txt')), BankCode.bca);
      expect(BankDetector.detect(fixture('bri.txt')), BankCode.bri);
      expect(BankDetector.detect(fixture('jago.txt')), BankCode.jago);
    });
    test('BRI yang menyebut "BANK CENTRAL ASIA" di transaksi tetap BRI', () {
      final t =
          '${fixture('bri.txt')}\nTransfer BI-Fast dari BANK CENTRAL ASIA -';
      expect(BankDetector.detect(t), BankCode.bri);
    });
  });

  group('BcaParser', () {
    final s = BcaParser().parse(fixture('bca.txt'));

    test('saldo, periode, rekening', () {
      expect(s.openingBalanceCents, 10000050);
      expect(s.closingBalanceCents, 149750050);
      expect(s.periodStart, DateTime(2026, 11, 1));
      expect(s.periodEnd, DateTime(2026, 11, 30));
      expect(s.accountNumberMasked, '•••• 7890');
    });

    test('baris: SALDO AWAL dilewati, multi-baris, DB, lintas halaman', () {
      expect(s.rows, hasLength(5));
      expect(s.rows.where((r) => r.isCredit), hasLength(2));
      final first = s.rows.first;
      expect(first.date, DateTime(2026, 11, 2));
      expect(first.amountCents, 50000000);
      expect(first.isCredit, isTrue);
      expect(first.balanceAfterCents, 60000050);
      expect(
        first.description,
        'TRSF E-BANKING CR 0211/FTSCY/WS00001 ANDI CONTOH',
      );
      expect(s.rows[1].description, 'BIAYA ADM 0998');
      expect(s.rows[1].isCredit, isFalse);
      expect(s.rows[2].balanceAfterCents, isNull);
      expect(s.rows.last.description, 'SETORAN TUNAI 5390');
    });

    test(
      'saldo cocok',
      () => expect(BalanceValidator.validate(s).isBalanced, isTrue),
    );
  });

  group('BriParser', () {
    final s = BriParser().parse(fixture('bri.txt'));

    test('saldo & periode', () {
      expect(s.openingBalanceCents, 5000000);
      expect(s.closingBalanceCents, 72995000);
      expect(s.periodStart, DateTime(2026, 11, 1));
      expect(s.periodEnd, DateTime(2026, 11, 30));
      expect(s.accountNumberMasked, '•••• 3004');
    });

    test('baris satu-baris, multi-baris, teller terpisah, tanpa teller', () {
      expect(s.rows, hasLength(6));
      expect(s.rows[0].isCredit, isTrue);
      expect(s.rows[0].date, DateTime(2026, 11, 3, 12, 31, 26));
      expect(s.rows[1].description, 'Transfer Ke Andi Contoh via BRImo');
      expect(
        s.rows[2].description,
        'Transfer BI-Fast ke Bank Lain - 000011112222 - Budi Contoh',
      );
      expect(s.rows[2].amountCents, 50000000);
      expect(s.rows[4].isCredit, isTrue);
      expect(s.rows[4].amountCents, 30000000);
      expect(s.rows[5].description, 'Admin Fee');
    });

    test('saldo berjalan & total cocok', () {
      expect(BalanceValidator.validate(s).isBalanced, isTrue);
      var bal = s.openingBalanceCents;
      for (final r in s.rows) {
        bal += r.signedCents;
        expect(r.balanceAfterCents, bal);
      }
    });
  });

  group('JagoParser (multi-pocket)', () {
    final s = JagoParser().parse(fixture('jago.txt'));

    test('hanya kantong IDR; saldo = jumlah kantong IDR', () {
      expect(s.pockets, {'Main Pocket', 'Tabungan'});
      expect(s.openingBalanceCents, 100000006);
      expect(s.closingBalanceCents, 125000010);
      expect(s.periodStart, DateTime(2026, 11, 1));
      expect(s.accountNumberMasked, '•••• 3000');
      expect(BalanceValidator.validate(s).isBalanced, isTrue);
    });

    test('baris, catatan, noise halaman, internal & bunga mikro', () {
      expect(s.rows, hasLength(7));
      final r0 = s.rows.first;
      expect(r0.date, DateTime(2026, 11, 1, 0, 28));
      expect(r0.amountCents, 30000000);
      expect(r0.isCredit, isFalse);
      expect(r0.description, contains('Pembelian Reksa Dana'));
      expect(r0.description, isNot(contains('#ID')));
      expect(s.rows.where((r) => r.isInternal), hasLength(2));
      final pos = s.rows.firstWhere((r) => r.description.contains('POS'));
      expect(pos.description, contains('+620000000000'));
      expect(pos.description, isNot(contains('Monthly Statements')));
      final interest = s.rows.last;
      expect(interest.amountCents, 4);
      expect(interest.amount, 0);
      expect(interest.pocket, 'Tabungan');
    });

    test('staging: internal & < Rp 1 dilewati, sisanya diimpor', () {
      final session = StagingBuilder.build(
        statement: s,
        accountId: 'jago',
        existing: const [],
      );
      expect(session.count(StagingStatus.skip), 3);
      expect(session.count(StagingStatus.baru), 4);
      var n = 0;
      final c = StagingBuilder.toCommit(session, idGen: () => 'id${n++}');
      expect(c.newTransactions, hasLength(4));
      expect(c.balanceDelta, -300000 + 2000000 - 100000 - 1350000);
      expect(c.newTransactions.first.note, 'Kantong: Main Pocket');
    });
  });

  test('registry: format rusak → pesan ramah', () {
    final reg = StatementParserRegistry([BcaParser()]);
    expect(
      () => reg.parse('REKENING TAHAPAN\nBCA berhak setiap saat'),
      throwsA(isA<StatementParseException>()),
    );
  });
}
