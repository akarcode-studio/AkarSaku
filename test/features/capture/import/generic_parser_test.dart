import 'dart:io';

import 'package:akarsaku/features/capture/import/balance_validator.dart';
import 'package:akarsaku/features/capture/import/bank_detector.dart';
import 'package:akarsaku/features/capture/import/category_guesser.dart';
import 'package:akarsaku/features/capture/import/parsers/bca_parser.dart';
import 'package:akarsaku/features/capture/import/statement_models.dart';
import 'package:akarsaku/features/capture/import/statement_parser.dart';
import 'package:flutter_test/flutter_test.dart';

String fixture(String name) =>
    File('test/fixtures/statements/$name').readAsStringSync();

void main() {
  final registry = StatementParserRegistry([BcaParser()]);

  group('Parser generik — layout Mandiri (format ID, kolom masuk/keluar)', () {
    final s = registry.parse(fixture('mandiri.txt'));

    test('bank, rekening, periode, saldo', () {
      expect(s.bank, BankCode.mandiri);
      expect(s.accountNumberMasked, '•••• 6543');
      expect(s.periodStart, DateTime(2026, 10, 1));
      expect(s.periodEnd, DateTime(2026, 10, 31));
      expect(s.openingBalanceCents, 150000000);
      expect(s.closingBalanceCents, 318373456);
    });

    test('baris & arah dari saldo berjalan, lintas halaman, multi-baris', () {
      expect(s.rows, hasLength(5));
      expect(s.rows.map((r) => r.isCredit), [true, false, false, false, true]);
      expect(s.rows[1].amountCents, 5500000);
      expect(s.rows[1].description, 'QRIS STARBUCKS SCBD');
      expect(s.rows[2].description, 'Pembayaran PLN Prabayar 123456789012');
      expect(s.rows[4].amountCents, 123456);
      expect(BalanceValidator.validate(s).isBalanced, isTrue);
    });

    test('kategori', () {
      String cat(int i) => CategoryGuesser.guess(
        s.rows[i].description,
        isCredit: s.rows[i].isCredit,
      );
      expect(
        [for (var i = 0; i < 5; i++) cat(i)],
        ['other_income', 'coffee', 'bills', 'bills', 'investment_return'],
      );
    });
  });

  group('Parser generik — layout BNI (format EN, penanda D/C)', () {
    final s = registry.parse(fixture('bni.txt'));

    test('saldo awal disimpulkan dari baris pertama', () {
      expect(s.bank, BankCode.bni);
      expect(s.openingBalanceCents, 100000000);
      expect(s.closingBalanceCents, 883500000);
      expect(s.periodStart, DateTime(2026, 9, 1));
      expect(s.rows.first.date, DateTime(2026, 9, 2));
      expect(s.rows.map((r) => r.isCredit), [false, true, false, false]);
      expect(BalanceValidator.validate(s).isBalanced, isTrue);
    });

    test('kategori', () {
      expect(
        s.rows
            .map(
              (r) => CategoryGuesser.guess(r.description, isCredit: r.isCredit),
            )
            .toList(),
        ['shopping', 'salary', 'transfer', 'bills'],
      );
    });
  });

  group('Parser generik — bank tak dikenal (Rp, tanda ±, tanggal teks)', () {
    final s = registry.parse(fixture('unknown_bank.txt'));

    test('tetap terbaca & seimbang', () {
      expect(s.bank, BankCode.other);
      expect(s.openingBalanceCents, 25000000);
      expect(s.closingBalanceCents, 112450000);
      expect(s.rows, hasLength(3));
      expect(s.rows[0].description, 'Pembelian Pulsa Telkomsel');
      expect(s.rows[0].date, DateTime(2026, 8, 3));
      expect(s.rows.map((r) => r.isCredit), [false, true, false]);
      expect(BalanceValidator.validate(s).isBalanced, isTrue);
    });
  });

  test('parser khusus gagal → fallback generik', () {
    // Teks BCA dengan layout yang tidak dikenali BcaParser (tanpa PERIODE).
    const text = '''
PT Bank Central Asia Tbk
Saldo Awal 100,000.00
01/11/2026 SETORAN TUNAI 50,000.00 CR 150,000.00
''';
    final s = registry.parse(text);
    expect(s.bank, BankCode.bca);
    expect(s.rows.single.isCredit, isTrue);
  });

  group('BankDetector — bank lain', () {
    test('nama bank di header menang atas bank di keterangan', () {
      expect(
        BankDetector.detect(
          'PT Bank Syariah Indonesia Tbk\n01/10 TRANSFER KE BANK MANDIRI',
        ),
        BankCode.bsi,
      );
      expect(BankDetector.detect('blu by BCA Digital'), BankCode.blu);
      expect(BankDetector.detect('PT Bank CIMB Niaga Tbk'), BankCode.cimb);
      expect(BankDetector.detect('PermataBank e-Statement'), BankCode.permata);
      expect(BankDetector.detect('PT Bank Neo Commerce Tbk'), BankCode.neo);
    });
  });

  group('CategoryGuesser — kata utuh & istilah bank', () {
    String debit(String d) => CategoryGuesser.guess(d, isCredit: false);

    test('tidak salah cocok di tengah kata', () {
      expect(debit('PEMBAYARAN KEMASAN PLASTIK'), 'other');
      expect(debit('BI-FAST TRANSFERS 0001'), 'other');
    });

    test('istilah mutasi bank Indonesia', () {
      expect(debit('PEMBELIAN REKSA DANA BIBIT'), 'savings');
      expect(debit('TOPUP GOPAY 0812xxxx'), 'transfer');
      expect(debit('TOPUP PULSA TELKOMSEL'), 'internet');
      expect(debit('TARIKAN ATM 12/10'), 'transfer');
      expect(debit('CICILAN KREDIVO'), 'bills');
      expect(debit('MCDONALDS SUDIRMAN'), 'food');
      expect(debit('BIAYA MATERAI'), 'bills');
      expect(
        CategoryGuesser.guess('JASA GIRO', isCredit: true),
        'investment_return',
      );
    });
  });
}
