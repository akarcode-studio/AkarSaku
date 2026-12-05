import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'statement_models.dart';
import 'statement_parser.dart';

/// Parser yang aktif. Kosong sampai parser tiap bank diverifikasi dengan
/// sampel e-statement asli (TASKS.md 1.3).
final parserRegistryProvider = Provider<StatementParserRegistry>(
  (_) => StatementParserRegistry(),
);

/// Contoh e-statement fiktif untuk mencoba alur Staging Review.
ParsedStatement sampleJagoStatement(DateTime today) {
  DateTime d(int ago) => DateTime(today.year, today.month, today.day - ago);
  return ParsedStatement(
    bank: BankCode.jago,
    openingBalance: 3500000,
    closingBalance: 3200000,
    rows: [
      ParsedRow(
        date: d(1),
        description: 'GOJEK *GORIDE',
        amount: 54000,
        isCredit: false,
        pocket: 'Kantong Utama',
      ),
      ParsedRow(
        date: d(2),
        description: 'TRF KE BCA 4821',
        amount: 500000,
        isCredit: false,
        pocket: 'Kantong Utama',
      ),
      ParsedRow(
        date: d(3),
        description: 'TRF DARI BCA 4821',
        amount: 354000,
        isCredit: true,
        pocket: 'Kantong Utama',
      ),
      ParsedRow(
        date: d(5),
        description: 'SPOTIFY P1234',
        amount: 64990,
        isCredit: false,
        pocket: 'Langganan',
      ),
      ParsedRow(
        date: d(6),
        description: 'INDOMARET JKT',
        amount: 35010,
        isCredit: false,
        pocket: 'Belanja',
      ),
    ],
  );
}
