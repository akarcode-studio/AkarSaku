import 'package:akarsaku/features/capture/import/statement_models.dart';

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
