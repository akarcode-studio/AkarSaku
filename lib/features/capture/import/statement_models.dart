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
  jago('Bank Jago'),
  blu('blu by BCA Digital'),
  bsi('BSI'),
  btn('BTN'),
  cimb('CIMB Niaga'),
  permata('Permata'),
  danamon('Danamon'),
  ocbc('OCBC'),
  maybank('Maybank'),
  panin('Panin'),
  mega('Bank Mega'),
  sinarmas('Bank Sinarmas'),
  uob('UOB'),
  dbs('DBS'),
  hsbc('HSBC'),
  btpn('BTPN'),
  muamalat('Muamalat'),
  bankDki('Bank DKI'),
  bjb('bank bjb'),
  jatim('Bank Jatim'),
  jateng('Bank Jateng'),
  allo('Allo Bank'),
  neo('Bank Neo Commerce'),
  lineBank('Hana / LINE Bank'),
  krom('Krom'),
  raya('Bank Raya'),
  honest('Honest', isCreditCard: true),

  /// Bank tidak dikenali — dibaca dengan parser generik.
  other('Bank Lain');

  const BankCode(this.label, {this.isCreditCard = false});
  final String label;

  /// Penerbit kartu kredit saja → impor ke rekening Kartu Kredit.
  final bool isCreditCard;
}

/// Satu baris mutasi hasil parse.
///
/// Nominal disimpan dalam **sen** (1/100 Rupiah) karena e-statement bank
/// mencantumkan desimal (mis. saldo `72,172.70`, bunga kantong `0,04`).
/// Validasi saldo dihitung dalam sen; nominal transaksi app memakai
/// [amount] (Rupiah, dibulatkan) agar konsisten dengan `int` Rupiah.
@immutable
class ParsedRow {
  const ParsedRow({
    required this.date,
    required this.description,
    required this.amountCents,
    required this.isCredit,
    this.balanceAfterCents,
    this.pocket,
    this.isInternal = false,
  }) : assert(amountCents > 0);

  final DateTime date;
  final String description;
  final int amountCents;
  final bool isCredit;
  final int? balanceAfterCents;

  /// Nama kantong (Bank Jago multi-pocket), null jika tidak relevan.
  final String? pocket;

  /// Pergerakan internal (mis. antar kantong Jago) — tidak diimpor sebagai
  /// transaksi, tapi tetap dihitung untuk validasi saldo.
  final bool isInternal;

  /// Nominal dalam Rupiah (pembulatan half-up). Bisa 0 untuk baris < Rp 0,50.
  int get amount => (amountCents + 50) ~/ 100;

  int get signed => isCredit ? amount : -amount;
  int get signedCents => isCredit ? amountCents : -amountCents;
}

/// Hasil parse satu dokumen e-statement.
@immutable
class ParsedStatement {
  const ParsedStatement({
    required this.bank,
    required this.openingBalanceCents,
    required this.closingBalanceCents,
    required this.rows,
    this.accountNumberMasked,
    this.periodStart,
    this.periodEnd,
    this.creditLimitCents,
    this.dueDate,
  });

  final BankCode bank;
  final int openingBalanceCents;
  final int closingBalanceCents;
  final List<ParsedRow> rows;
  final String? accountNumberMasked;
  final DateTime? periodStart;
  final DateTime? periodEnd;

  /// Limit kredit (tagihan kartu kredit saja).
  final int? creditLimitCents;

  /// Tanggal jatuh tempo pembayaran (tagihan kartu kredit saja).
  final DateTime? dueDate;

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
