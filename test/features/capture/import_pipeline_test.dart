import 'package:akarsaku/features/capture/import/balance_validator.dart';
import 'package:akarsaku/features/capture/import/bank_detector.dart';
import 'package:akarsaku/features/capture/import/category_guesser.dart';
import 'package:akarsaku/features/capture/import/deduplication_service.dart';
import 'package:akarsaku/features/capture/import/staging.dart';
import 'package:akarsaku/features/capture/import/statement_models.dart';
import 'package:akarsaku/features/capture/import/statement_parser.dart';
import 'package:akarsaku/features/capture/import/transfer_pairing_service.dart';
import 'package:akarsaku/shared/models/transaction.dart';
import 'package:flutter_test/flutter_test.dart';

TransactionRecord tx(
  String id,
  String acc,
  TxType type,
  int amount,
  DateTime date, {
  bool verified = false,
  String? paired,
}) => TransactionRecord(
  id: id,
  accountId: acc,
  type: type,
  amount: amount,
  categoryId: 'food',
  title: id,
  date: date,
  isVerifiedByPdf: verified,
  pairedTransferId: paired,
);

ParsedRow row(
  DateTime d,
  int amount, {
  bool credit = false,
  String desc = 'X',
}) => ParsedRow(
  date: d,
  description: desc,
  amountCents: amount * 100,
  isCredit: credit,
);

void main() {
  final d0 = DateTime(2026, 12, 10);
  DateTime plus(int n) => DateTime(2026, 12, 10 + n);

  group('BalanceValidator', () {
    test('cocok bila awal + kredit − debit == akhir', () {
      final s = ParsedStatement(
        bank: BankCode.bca,
        openingBalanceCents: (1000000) * 100,
        closingBalanceCents: (1150000) * 100,
        rows: [row(d0, 50000), row(d0, 200000, credit: true)],
      );
      final c = BalanceValidator.validate(s);
      expect(c.totalCreditCents, 20000000);
      expect(c.totalDebitCents, 5000000);
      expect(c.isBalanced, isTrue);
    });

    test('selisih dilaporkan', () {
      final s = ParsedStatement(
        bank: BankCode.bca,
        openingBalanceCents: (1000000) * 100,
        closingBalanceCents: (900000) * 100,
        rows: [row(d0, 50000)],
      );
      final c = BalanceValidator.validate(s);
      expect(c.isBalanced, isFalse);
      expect(c.differenceRupiah, -50000);
    });
  });

  group('DeduplicationService', () {
    test('cocok dalam ±1 hari & nominal sama di akun yang sama', () {
      final m = DeduplicationService.findMatches(
        rows: [row(d0, 72000)],
        accountId: 'a',
        existing: [tx('m1', 'a', TxType.expense, 72000, plus(1))],
      );
      expect(m.single.transaction.id, 'm1');
    });

    test(
      'tidak cocok bila beda 2 hari, beda nominal, beda akun, atau beda arah',
      () {
        List<DuplicateMatch> f(TransactionRecord t) =>
            DeduplicationService.findMatches(
              rows: [row(d0, 72000)],
              accountId: 'a',
              existing: [t],
            );
        expect(f(tx('x', 'a', TxType.expense, 72000, plus(2))), isEmpty);
        expect(f(tx('x', 'a', TxType.expense, 72001, d0)), isEmpty);
        expect(f(tx('x', 'b', TxType.expense, 72000, d0)), isEmpty);
        expect(f(tx('x', 'a', TxType.income, 72000, d0)), isEmpty);
      },
    );

    test('transaksi yang sudah terverifikasi PDF tidak dicocokkan ulang', () {
      final m = DeduplicationService.findMatches(
        rows: [row(d0, 1000)],
        accountId: 'a',
        existing: [tx('v', 'a', TxType.expense, 1000, d0, verified: true)],
      );
      expect(m, isEmpty);
    });

    test(
      'satu transaksi manual hanya dipakai sekali; pilih tanggal terdekat',
      () {
        final m = DeduplicationService.findMatches(
          rows: [row(d0, 1000), row(plus(1), 1000)],
          accountId: 'a',
          existing: [tx('m1', 'a', TxType.expense, 1000, plus(1))],
        );
        expect(m, hasLength(1));
        expect(m.single.rowIndex, 0);
      },
    );

    test('memilih kandidat dengan jarak tanggal terkecil', () {
      final m = DeduplicationService.findMatches(
        rows: [row(d0, 1000)],
        accountId: 'a',
        existing: [
          tx('far', 'a', TxType.expense, 1000, plus(1)),
          tx('near', 'a', TxType.expense, 1000, d0),
        ],
      );
      expect(m.single.transaction.id, 'near');
    });
  });

  group('TransferPairingService', () {
    TransferCandidate c(
      String ref,
      String acc,
      int amt,
      bool credit,
      DateTime d,
    ) => TransferCandidate(
      ref: ref,
      accountId: acc,
      date: d,
      amount: amt,
      isCredit: credit,
    );

    test('keluar di A & masuk di B dalam ±1 hari → pair', () {
      final p = TransferPairingService.pair([
        c('o', 'A', 500000, false, d0),
        c('i', 'B', 500000, true, plus(1)),
      ]);
      expect(p.single.outgoing.ref, 'o');
      expect(p.single.incoming.ref, 'i');
    });

    test('akun sama, beda nominal, atau > 1 hari → tidak dipasangkan', () {
      expect(
        TransferPairingService.pair([
          c('o', 'A', 1, false, d0),
          c('i', 'A', 1, true, d0),
        ]),
        isEmpty,
      );
      expect(
        TransferPairingService.pair([
          c('o', 'A', 1, false, d0),
          c('i', 'B', 2, true, d0),
        ]),
        isEmpty,
      );
      expect(
        TransferPairingService.pair([
          c('o', 'A', 1, false, d0),
          c('i', 'B', 1, true, plus(2)),
        ]),
        isEmpty,
      );
    });

    test('setiap pemasukan hanya dipasangkan sekali', () {
      final p = TransferPairingService.pair([
        c('o1', 'A', 100, false, d0),
        c('o2', 'C', 100, false, d0),
        c('i', 'B', 100, true, d0),
      ]);
      expect(p, hasLength(1));
    });
  });

  group('BankDetector', () {
    test('mengenali 8 bank dari header', () {
      expect(
        BankDetector.detect('PT Bank Central Asia Tbk\nREKENING TAHAPAN'),
        BankCode.bca,
      );
      expect(
        BankDetector.detect('PT BANK RAKYAT INDONESIA (PERSERO)'),
        BankCode.bri,
      );
      expect(
        BankDetector.detect('PT Bank Mandiri (Persero) Tbk'),
        BankCode.mandiri,
      );
      expect(BankDetector.detect('PT Bank Negara Indonesia'), BankCode.bni);
      expect(
        BankDetector.detect('PT Bank Seabank Indonesia'),
        BankCode.seabank,
      );
      expect(
        BankDetector.detect('PT Super Bank Indonesia'),
        BankCode.superbank,
      );
      expect(
        BankDetector.detect('Jenius — PT Bank SMBC Indonesia'),
        BankCode.jenius,
      );
      expect(BankDetector.detect('PT Bank Jago Tbk — Kantong'), BankCode.jago);
      expect(BankDetector.detect('Laporan acak'), isNull);
    });
  });

  group('StatementParserRegistry', () {
    test('bank tak dikenal / belum didukung → exception ramah', () {
      final r = StatementParserRegistry();
      expect(() => r.parse('acak'), throwsA(isA<StatementParseException>()));
      expect(
        () => r.parse('PT Bank Jago Tbk'),
        throwsA(
          isA<StatementParseException>().having(
            (e) => e.message,
            'message',
            contains('Tidak ada transaksi'),
          ),
        ),
      );
    });
  });

  test('CategoryGuesser', () {
    expect(
      CategoryGuesser.guess('GOJEK *GORIDE', isCredit: false),
      'transport',
    );
    expect(
      CategoryGuesser.guess('NETFLIX.COM', isCredit: false),
      'subscription',
    );
    expect(CategoryGuesser.guess('GAJI DESEMBER', isCredit: true), 'salary');
    expect(CategoryGuesser.guess('TRF MASUK', isCredit: true), 'other_income');
    expect(CategoryGuesser.guess('ZZZ', isCredit: false), 'other');
  });

  group('StagingBuilder', () {
    final statement = ParsedStatement(
      bank: BankCode.jago,
      openingBalanceCents: (1000000) * 100,
      closingBalanceCents: (1000000 - 54000 - 500000 + 300000 - 20000) * 100,
      rows: [
        row(d0, 54000, desc: 'GOJEK'), // merge dengan manual
        row(d0, 500000, desc: 'TRF KE BCA'), // pair dengan income di BCA
        row(plus(1), 300000, credit: true, desc: 'GAJI'), // baru
        row(plus(2), 20000, desc: 'INDOMARET'), // baru
      ],
    );
    final existing = [
      tx('manual-gojek', 'jago', TxType.expense, 54000, plus(1)),
      tx('bca-in', 'bca', TxType.income, 500000, d0),
    ];

    test('status Merge / Pair / Baru', () {
      final s = StagingBuilder.build(
        statement: statement,
        accountId: 'jago',
        existing: existing,
      );
      expect(s.balanceCheck.isBalanced, isTrue);
      expect(s.items.map((i) => i.status).toList(), [
        StagingStatus.merge,
        StagingStatus.pair,
        StagingStatus.baru,
        StagingStatus.baru,
      ]);
      expect(s.items[1].pairedRef, 'tx:bca-in');
      expect(s.items[2].categoryId, 'salary');
      expect(s.items[3].categoryId, 'groceries');
    });

    test('toCommit: merge tidak menggandakan, saldo hanya dari baris baru', () {
      var s = StagingBuilder.build(
        statement: statement,
        accountId: 'jago',
        existing: existing,
      );
      s = s.updateItem(3, (i) => i.copyWith(included: false)); // user uncheck
      var n = 0;
      final c = StagingBuilder.toCommit(s, idGen: () => 'new${n++}');
      expect(c.verifiedTransactionIds, ['manual-gojek']);
      expect(c.newTransactions, hasLength(2));
      expect(c.newTransactions.every((t) => t.isVerifiedByPdf), isTrue);
      expect(c.newTransactions.first.type, TxType.transfer);
      expect(c.newTransactions.first.pairedTransferId, 'bca-in');
      expect(c.pairUpdates, {'bca-in': 'new0'});
      expect(c.balanceDelta, -500000 + 300000);
    });
  });
}
