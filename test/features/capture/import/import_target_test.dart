import 'package:akarsaku/features/capture/import/import_target.dart';
import 'package:akarsaku/features/capture/import/statement_models.dart';
import 'package:akarsaku/shared/models/account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ParsedStatement bcaStmt(String last4) => ParsedStatement(
    bank: BankCode.bca,
    openingBalanceCents: 10000000,
    closingBalanceCents: 10000000,
    rows: const [],
    accountNumberMasked: '•••• $last4',
  );

  test('cocokkan rekening BCA manual tanpa bankCode & tanpa no rekening', () {
    const manualBca = Account(
      id: 'a1',
      name: 'BCA',
      type: AccountType.bank,
      balance: 0,
    );
    final res = ImportTargetResolver.resolve(
      const [manualBca],
      bcaStmt('3680'),
      idGen: () => 'new1',
    );
    expect(res.isNew, isFalse);
    expect(res.resolved.id, 'a1');
  });

  test('cocokkan rekening BCA berdasarkan accountNumber 4 digit terakhir', () {
    const bca1 = Account(
      id: 'a1',
      name: 'BCA Pribadi',
      type: AccountType.bank,
      balance: 0,
      accountNumber: '1234561111',
    );
    const bca2 = Account(
      id: 'a2',
      name: 'BCA Bisnis',
      type: AccountType.bank,
      balance: 0,
      accountNumber: '9876543680',
    );
    final res = ImportTargetResolver.resolve(
      const [bca1, bca2],
      bcaStmt('3680'),
      idGen: () => 'new1',
    );
    expect(res.isNew, isFalse);
    expect(res.resolved.id, 'a2');
  });

  test('buat rekening baru otomatis bila no rekening BCA berbeda', () {
    const bca1 = Account(
      id: 'a1',
      name: 'BCA Pribadi',
      type: AccountType.bank,
      balance: 0,
      accountNumber: '1234561111',
    );
    final res = ImportTargetResolver.resolve(
      const [bca1],
      bcaStmt('3680'),
      idGen: () => 'new1',
    );
    expect(res.isNew, isTrue);
    expect(res.resolved.id, 'new1');
    expect(res.resolved.accountNumber, '3680');
  });
}
