import 'dart:convert';
import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Ekstraksi teks e-statement 100% on-device. Teks mentah TIDAK boleh
/// di-log (SECURITY.md §4).
abstract final class StatementTextExtractor {
  static String fromBytes(
    Uint8List bytes, {
    required String extension,
    String? password,
  }) {
    if (extension.toLowerCase() == 'csv') {
      return utf8.decode(bytes, allowMalformed: true);
    }
    final doc = PdfDocument(inputBytes: bytes, password: password);
    try {
      return PdfTextExtractor(doc).extractText(layoutText: true);
    } finally {
      doc.dispose();
    }
  }
}
