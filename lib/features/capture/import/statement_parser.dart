import 'bank_detector.dart';
import 'statement_models.dart';

/// Kontrak parser per bank. Implementasi menerima teks hasil ekstraksi PDF
/// (Syncfusion) atau isi CSV — parsing 100% on-device (SECURITY.md §4).
abstract interface class StatementParser {
  BankCode get bank;
  ParsedStatement parse(String text);
}

/// Registry parser. Parser per bank didaftarkan di sini setelah
/// diverifikasi dengan sampel e-statement asli (lihat TASKS.md 1.3).
class StatementParserRegistry {
  StatementParserRegistry([Iterable<StatementParser> parsers = const []])
    : _parsers = {for (final p in parsers) p.bank: p};

  final Map<BankCode, StatementParser> _parsers;

  Set<BankCode> get supported => _parsers.keys.toSet();

  ParsedStatement parse(String text) {
    final bank = BankDetector.detect(text);
    if (bank == null) {
      throw StatementParseException('Bank tidak dikenali dari header dokumen.');
    }
    final parser = _parsers[bank];
    if (parser == null) {
      throw StatementParseException(
        'Format e-statement ${bank.label} belum didukung.',
      );
    }
    return parser.parse(text);
  }
}
