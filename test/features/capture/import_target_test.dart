import 'package:akarsaku/features/capture/import/import_target.dart';
import 'package:akarsaku/features/capture/import/statement_models.dart';
import 'package:akarsaku/shared/models/account.dart';
import 'package:flutter_test/flutter_test.dart';

ParsedStatement _st(BankCode b, {String? masked, int opening = 1234550}) =>
    ParsedStatement(
      bank: b,
      openingBalanceCents: opening,
      closingBalanceCents: opening,
      rows: const [],
      accountNumberMasked: masked,
    );

Account _acc(String id, String? code, {String? masked}) => Account(
  id: id,
  name: id,
  type: AccountType.bank,
  balance: 0,
  bankCode: code,
  maskedNumber: masked,
);

void main() {
  test('bankCodeOf sama dengan kode di form Tambah Akun', () {
    expect(bankCodeOf(BankCode.bca), 'BCA');
    expect(bankCodeOf(BankCode.jago), 'JAGO');
    expect(bankCodeOf(BankCode.seabank), 'SEABANK');
  });

  test('cocok berdasarkan bank, lalu 4 digit terakhir', () {
    final accs = [
      _acc('bca1', 'BCA', masked: '•••• 1111'),
      _acc('bca2', 'BCA', masked: '•••• 7890'),
      _acc('bri', 'BRI'),
    ];
    expect(
      ImportTargetResolver.match(
        accs,
        _st(BankCode.bca, masked: '•••• 7890'),
      )?.id,
      'bca2',
    );
    expect(ImportTargetResolver.match(accs, _st(BankCode.bri))?.id, 'bri');
    // Dua rekening BCA tanpa nomor yang cocok → tidak menebak.
    expect(ImportTargetResolver.match(accs, _st(BankCode.bca)), isNull);
    expect(ImportTargetResolver.match(accs, _st(BankCode.jago)), isNull);
  });

  test('tanpa rekening cocok → rekening baru dengan saldo awal PDF', () {
    final t = ImportTargetResolver.resolve(
      const [],
      _st(BankCode.jago, masked: '•••• 3004', opening: 1234550),
      idGen: () => 'new1',
    );
    expect(t.isNew, isTrue);
    final a = t.resolved;
    expect(a.id, 'new1');
    expect(a.name, 'Bank Jago');
    expect(a.bankCode, 'JAGO');
    expect(a.maskedNumber, '•••• 3004');
    expect(a.balance, 12346); // Rp 12.345,50 → dibulatkan
  });

  test('rekening pilihan user menang atas pencocokan otomatis', () {
    final accs = [_acc('bca', 'BCA'), _acc('lain', null)];
    final t = ImportTargetResolver.resolve(
      accs,
      _st(BankCode.bca),
      selectedAccountId: 'lain',
      idGen: () => 'x',
    );
    expect(t.isNew, isFalse);
    expect(t.resolved.id, 'lain');
  });
}
