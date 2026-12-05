import 'package:flutter/foundation.dart';

/// Kode bank yang didukung (SPEC.md §2.1).
enum BankCode {
  bca('BCA'),
  bri('BRI'),
  mandiri('Mandiri'),
  bni('BNI'),
  seabank('SeaBank'),
  superbank('Superbank'),
  jenius('Jenius'),
  jago('Bank Jago');

  const BankCode(this.label);
  final String label;
}

/// Satu baris mutasi hasil parse. [amount] selalu positif; arah ditentukan
/// oleh [isCredit] (true = uang masuk).
@immutable
class ParsedRow {
  const ParsedRow({
    required this.date,
    required this.description,
    required this.amount,
    required this.isCredit,
    this.balanceAfter,
    this.pocket,
  }) : assert(amount > 0);

  final DateTime date;
  final String description;
  final int amount;
  final bool isCredit;
  final int? balanceAfter;

  /// Nama kantong (Bank Jago multi-pocket), null jika tidak relevan.
  final String? pocket;

  int get signed => isCredit ? amount : -amount;
}

/// Hasil parse satu dokumen e-statement.
@immutable
class ParsedStatement {
  const ParsedStatement({
    required this.bank,
    required this.openingBalance,
    required this.closingBalance,
    required this.rows,
    this.accountNumberMasked,
    this.periodStart,
    this.periodEnd,
  });

  final BankCode bank;
  final int openingBalance;
  final int closingBalance;
  final List<ParsedRow> rows;
  final String? accountNumberMasked;
  final DateTime? periodStart;
  final DateTime? periodEnd;

  /// Daftar kantong unik (multi-pocket).
  Set<String> get pockets =>
      rows.map((r) => r.pocket).whereType<String>().toSet();
}

class StatementParseException implements Exception {
  StatementParseException(this.message);
  final String message;
  @override
  String toString() => 'StatementParseException: $message';
}
