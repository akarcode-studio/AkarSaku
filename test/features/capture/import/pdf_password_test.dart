import 'dart:typed_data';

import 'package:akarsaku/features/capture/import/pdf_text_extractor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

Uint8List _lockedPdf(String password) {
  final doc = PdfDocument();
  doc.pages.add().graphics.drawString(
    'SALDO AWAL 1,000.00',
    PdfStandardFont(PdfFontFamily.helvetica, 12),
  );
  doc.security.userPassword = password;
  final bytes = Uint8List.fromList(doc.saveSync());
  doc.dispose();
  return bytes;
}

void main() {
  final bytes = _lockedPdf('123456');

  test('PDF terkunci tanpa password → error menyebut "password"', () {
    expect(
      () => StatementTextExtractor.fromBytes(bytes, extension: 'pdf'),
      throwsA(
        predicate((e) => e.toString().toLowerCase().contains('password')),
      ),
    );
  });

  test('PDF terkunci dengan password benar → teks terbaca', () {
    final text = StatementTextExtractor.fromBytes(
      bytes,
      extension: 'pdf',
      password: '123456',
    );
    expect(text, contains('SALDO AWAL'));
  });

  test('password salah → error menyebut "password"', () {
    expect(
      () => StatementTextExtractor.fromBytes(
        bytes,
        extension: 'pdf',
        password: 'salah',
      ),
      throwsA(
        predicate((e) => e.toString().toLowerCase().contains('password')),
      ),
    );
  });
}
