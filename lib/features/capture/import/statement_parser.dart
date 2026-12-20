import 'balance_validator.dart';
import 'bank_detector.dart';
import 'parsers/generic_parser.dart';
import 'statement_models.dart';

/// Kontrak parser per bank. Implementasi menerima teks hasil ekstraksi PDF
/// (Syncfusion) atau isi CSV — parsing 100% on-device (SECURITY.md §4).
abstract interface class StatementParser {
  BankCode get bank;
  ParsedStatement parse(String text);
}

/// Registry parser. Bank dengan parser khusus (diverifikasi dengan sampel
/// e-statement asli, TASKS.md 1.3) memakai parser itu; bank lain — dan
/// parser khusus yang gagal / saldonya tidak cocok — memakai
/// [GenericStatementParser].
class StatementParserRegistry {
  StatementParserRegistry([Iterable<StatementParser> parsers = const []])
    : _parsers = {for (final p in parsers) p.bank: p};

  final Map<BankCode, StatementParser> _parsers;

  /// Bank dengan parser khusus.
  Set<BankCode> get supported => _parsers.keys.toSet();

  ParsedStatement parse(String text) {
    final bank = BankDetector.detect(text) ?? BankCode.other;
    final specific = _parsers[bank];
    if (specific == null) return GenericStatementParser(bank).parse(text);

    final ParsedStatement result;
    try {
      result = specific.parse(text);
    } on StatementParseException {
      final generic = _tryGeneric(bank, text);
      if (generic != null) return generic;
      rethrow;
    }
    if (BalanceValidator.validate(result).isBalanced) return result;
    final generic = _tryGeneric(bank, text);
    return generic != null && BalanceValidator.validate(generic).isBalanced
        ? generic
        : result;
  }

  static ParsedStatement? _tryGeneric(BankCode bank, String text) {
    try {
      return GenericStatementParser(bank).parse(text);
    } on StatementParseException {
      return null;
    }
  }
}
