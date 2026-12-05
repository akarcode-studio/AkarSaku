import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'parsers/bca_parser.dart';
import 'parsers/bri_parser.dart';
import 'parsers/jago_parser.dart';
import 'statement_models.dart';
import 'statement_parser.dart';

/// Parser yang aktif — hanya bank yang sudah diverifikasi dengan sampel
/// e-statement asli (TASKS.md 1.3).
final parserRegistryProvider = Provider<StatementParserRegistry>(
  (_) => StatementParserRegistry([BcaParser(), BriParser(), JagoParser()]),
);

/// Contoh e-statement fiktif untuk mencoba alur Staging Review.
ParsedStatement sampleJagoStatement(DateTime today) {
  DateTime d(int ago) => DateTime(today.year, today.month, today.day - ago);
  return ParsedStatement(
    bank: BankCode.jago,
    openingBalanceCents: 350000000,
    closingBalanceCents: 320000000,
    rows: [
      ParsedRow(
        date: d(1),
        description: 'GOJEK *GORIDE',
        amountCents: 5400000,
        isCredit: false,
        pocket: 'Kantong Utama',
      ),
      ParsedRow(
        date: d(2),
        description: 'TRF KE BCA 4821',
        amountCents: 50000000,
        isCredit: false,
        pocket: 'Kantong Utama',
      ),
      ParsedRow(
        date: d(3),
        description: 'TRF DARI BCA 4821',
        amountCents: 35400000,
        isCredit: true,
        pocket: 'Kantong Utama',
      ),
      ParsedRow(
        date: d(5),
        description: 'SPOTIFY P1234',
        amountCents: 6499000,
        isCredit: false,
        pocket: 'Langganan',
      ),
      ParsedRow(
        date: d(6),
        description: 'INDOMARET JKT',
        amountCents: 3501000,
        isCredit: false,
        pocket: 'Belanja',
      ),
    ],
  );
}
