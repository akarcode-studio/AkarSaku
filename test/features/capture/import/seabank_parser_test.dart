import 'package:akarsaku/features/capture/import/balance_validator.dart';
import 'package:akarsaku/features/capture/import/bank_detector.dart';
import 'package:akarsaku/features/capture/import/parsers/seabank_parser.dart';
import 'package:akarsaku/features/capture/import/statement_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const sampleSeaBank = '''
REKENING KORAN
S/N S01-261130SAMPLE01
01 DEC 2026
halaman dr 12
ANDI PRATAMA
RINGKASAN REKENING
01 NOV 2026 sampai 30 NOV 2026
REKENINGSALDO AWAL (IDR)TRANSAKSI KELUAR (IDR)TRANSAKSI MASUK (IDR)SALDO AKHIR (IDR)
TABUNGAN1.000.000350.000500.2501.150.250
TOTAL: 1.150.250
TABUNGAN - RINCIAN TRANSAKSI
TANGGALTRANSAKSIKELUAR (IDR)MASUK (IDR)SALDO AKHIR (IDR)
01 NOV
Bunga Tabungan
Bunga
2501.000.250
02 NOV
WARUNG KOPI
BCA 1234567890
Transfer
150.000850.250
03 NOV
JAGO 9876543210
Transfer
200.000650.250
05 NOV
GAJI FREELANCE
NOBU BANK
Transfer
500.0001.150.250
Hubungi kami
Emailcs@seabank.co.id
NO. REKENING SEABANK: 901234567890
''';

  test(
    'BankDetector mendeteksi SeaBank walau ada kata JAGO & BCA di mutasi',
    () {
      expect(BankDetector.detect(sampleSeaBank), BankCode.seabank);
    },
  );

  test('SeaBankParser mem-parse kolom menempel & lolos BalanceValidator', () {
    final stmt = SeaBankParser().parse(sampleSeaBank);
    expect(stmt.bank, BankCode.seabank);
    expect(stmt.openingBalanceCents, 1000000 * 100);
    expect(stmt.closingBalanceCents, 1150250 * 100);
    expect(stmt.accountNumberMasked, '•••• 7890');
    expect(stmt.rows.length, 4);

    expect(stmt.rows[0].isCredit, isTrue);
    expect(stmt.rows[0].amountCents, 250 * 100);

    expect(stmt.rows[1].isCredit, isFalse);
    expect(stmt.rows[1].amountCents, 150000 * 100);

    expect(stmt.rows[2].isCredit, isFalse);
    expect(stmt.rows[2].amountCents, 200000 * 100);

    expect(stmt.rows[3].isCredit, isTrue);
    expect(stmt.rows[3].amountCents, 500000 * 100);

    final check = BalanceValidator.validate(stmt);
    expect(check.isBalanced, isTrue);
    expect(check.differenceCents, 0);
  });
}
