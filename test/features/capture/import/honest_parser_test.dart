import 'dart:io';

import 'package:akarsaku/features/capture/import/balance_validator.dart';
import 'package:akarsaku/features/capture/import/bank_detector.dart';
import 'package:akarsaku/features/capture/import/category_guesser.dart';
import 'package:akarsaku/features/capture/import/import_target.dart';
import 'package:akarsaku/features/capture/import/parsers/honest_parser.dart';
import 'package:akarsaku/features/capture/import/statement_models.dart';
import 'package:akarsaku/shared/models/account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final text = File('test/fixtures/statements/honest.txt').readAsStringSync();

  test('terdeteksi sebagai Honest (kartu kredit)', () {
    expect(BankDetector.detect(text), BankCode.honest);
    expect(BankCode.honest.isCreditCard, isTrue);
  });

  group('HonestParser', () {
    final s = HonestParser().parse(text);

    test('baris template tersembunyi diabaikan, kolom menempel dipisah', () {
      expect(s.rows, hasLength(5));
      expect(s.rows.every((r) => r.date.year == 2026), isTrue);
      expect(s.rows[0].description, 'TOKO CONTOH 21');
      expect(s.rows[0].amountCents, 10000000);
      expect(
        s.rows[1].description,
        'COFF.EE* CONTOH BUYMEACOFFEE. US (XXX 25.00 x XXX 16,000)',
      );
      expect(s.rows[2].description, 'BP AKR KALIDERES JAKARTA BARAT ID');
    });

    test('belanja = debit, pembayaran = kredit', () {
      expect(s.rows.map((r) => r.isCredit), [false, false, false, true, false]);
    });

    test('saldo utang dari ringkasan akun & seimbang', () {
      expect(s.openingBalanceCents, -25000000);
      expect(s.closingBalanceCents, -105000000);
      expect(s.periodStart, DateTime(2026, 7, 27));
      expect(s.periodEnd, DateTime(2026, 8, 10));
      expect(BalanceValidator.validate(s).isBalanced, isTrue);
    });

    test('kategori', () {
      expect(
        s.rows
            .map(
              (r) => CategoryGuesser.guess(r.description, isCredit: r.isCredit),
            )
            .toList(),
        ['other', 'gift', 'fuel', 'other_income', 'bills'],
      );
    });

    test('limit kredit & jatuh tempo dari tagihan', () {
      expect(s.creditLimitCents, 1000000000);
      expect(s.dueDate, DateTime(2026, 8, 26));
    });

    test('rekening Honest lama bertipe Bank → jadi Kartu Kredit + limit', () {
      const legacy = Account(
        id: 'h1',
        name: 'Honest',
        type: AccountType.bank,
        balance: 0,
      );
      expect(ImportTargetResolver.match([legacy], s)?.id, 'h1');
      final u = ImportTargetResolver.withStatementInfo(legacy, s);
      expect(u.type, AccountType.creditCard);
      expect(u.ccMeta!.creditLimit, 10000000);
      expect(u.ccMeta!.billingDate, 10);
      expect(u.ccMeta!.dueDate, 26);
    });

    test('impor ke rekening kartu kredit, bukan rekening bank', () {
      const card = Account(
        id: 'cc1',
        name: 'Honest',
        type: AccountType.creditCard,
        balance: -250000,
      );
      const bank = Account(
        id: 'b1',
        name: 'Honest',
        type: AccountType.bank,
        balance: 0,
      );
      expect(ImportTargetResolver.match([bank, card], s)?.id, 'cc1');
      final created = ImportTargetResolver.newAccountFor(s, id: 'n');
      expect(created.type, AccountType.creditCard);
      expect(created.balance, -250000);
    });
  });
}
