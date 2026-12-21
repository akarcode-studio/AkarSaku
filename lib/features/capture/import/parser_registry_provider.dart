import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'parsers/bca_parser.dart';
import 'parsers/bri_parser.dart';
import 'parsers/honest_parser.dart';
import 'parsers/jago_parser.dart';
import 'parsers/seabank_parser.dart';
import 'statement_parser.dart';

/// Parser yang aktif — hanya bank yang sudah diverifikasi dengan sampel
/// e-statement asli (TASKS.md 1.3).
final parserRegistryProvider = Provider<StatementParserRegistry>(
  (_) => StatementParserRegistry([
    BcaParser(),
    BriParser(),
    HonestParser(),
    JagoParser(),
    SeaBankParser(),
  ]),
);
