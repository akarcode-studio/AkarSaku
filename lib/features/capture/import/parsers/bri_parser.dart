import '../statement_models.dart';
import '../statement_parser.dart';
import 'parse_utils.dart';

/// Parser e-statement BRI / BRImo ("Laporan Transaksi Finansial").
///
/// Baris transaksi:
/// ```
/// 03/10/26 12:41:30 Transfer Ke … via BRImo 8888230 111,550.00 0.00 2,707,594.00
/// 03/10/26 12:50:42 Transfer BI-Fast ke Bank Lain - … -
/// <lanjutan>
/// 8888067 2,595,094.00 0.00 12,500.00     ← teller debet kredit saldo
/// ```
/// Ringkasan: baris setelah "Closing Balance" berisi
/// `saldoAwal totalDebet totalKredit saldoAkhir`.
class BriParser implements StatementParser {
  @override
  BankCode get bank => BankCode.bri;

  static final _rowStart = RegExp(
    r'^(\d{2})/(\d{2})/(\d{2})\s+(\d{2}):(\d{2}):(\d{2})(?:\s+(.*))?$',
  );
  static final _amountsTail = RegExp(
    '(?:^|\\s)(${ParseUtils.en})\\s+(${ParseUtils.en})\\s+(-?${ParseUtils.en})\\s*\$',
  );
  static final _summary = RegExp(
    '^(-?${ParseUtils.en})\\s+(${ParseUtils.en})\\s+(${ParseUtils.en})\\s+(-?${ParseUtils.en})\$',
  );
  static final _account = RegExp(r':\s*(\d{10,20})\s');
  static final _period = RegExp(
    r'(\d{2})/(\d{2})/(\d{2})\s*-\s*(\d{2})/(\d{2})/(\d{2})',
  );
  static final _trailingDigits = RegExp(r'(?:\s+\d{1,9})+$');

  @override
  ParsedStatement parse(String text) {
    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final rows = <ParsedRow>[];
    List<String>? block;
    int? opening;
    int? closing;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final start = _rowStart.firstMatch(line);
      if (start != null) {
        block = [line];
      } else if (block != null) {
        block.add(line);
      } else {
        // Ringkasan saldo.
        final s = _summary.firstMatch(line);
        if (s != null &&
            i > 0 &&
            lines
                .sublist(i - 8 < 0 ? 0 : i - 8, i)
                .any((l) => l.contains('Closing Balance'))) {
          opening = ParseUtils.enCents(s.group(1)!);
          closing = ParseUtils.enCents(s.group(4)!);
        }
        continue;
      }
      final m = _amountsTail.firstMatch(line);
      if (m == null) continue;
      final row = _toRow(block, m);
      if (row != null) rows.add(row);
      block = null;
    }

    if (opening == null || closing == null) {
      throw StatementParseException('Ringkasan saldo BRI tidak ditemukan.');
    }
    final acc = _account.firstMatch(text)?.group(1);
    final p = _period.firstMatch(text);
    DateTime d(String dd, String mm, String yy) =>
        DateTime(2000 + int.parse(yy), int.parse(mm), int.parse(dd));
    return ParsedStatement(
      bank: bank,
      openingBalanceCents: opening,
      closingBalanceCents: closing,
      rows: rows,
      accountNumberMasked: acc == null ? null : ParseUtils.maskAccount(acc),
      periodStart: p == null ? null : d(p.group(1)!, p.group(2)!, p.group(3)!),
      periodEnd: p == null ? null : d(p.group(4)!, p.group(5)!, p.group(6)!),
    );
  }

  ParsedRow? _toRow(List<String> block, RegExpMatch amounts) {
    final s = _rowStart.firstMatch(block.first)!;
    final debit = ParseUtils.enCents(amounts.group(1)!);
    final credit = ParseUtils.enCents(amounts.group(2)!);
    if (debit == 0 && credit == 0) return null;
    final content = [s.group(7) ?? '', ...block.skip(1)];
    final last = content.length - 1;
    content[last] = content[last].substring(
      0,
      content[last].length - (block.last.length - amounts.start),
    );
    var desc = ParseUtils.clean(content.join(' '));
    desc = desc.replaceFirst(_trailingDigits, '').trim();
    return ParsedRow(
      date: DateTime(
        2000 + int.parse(s.group(3)!),
        int.parse(s.group(2)!),
        int.parse(s.group(1)!),
        int.parse(s.group(4)!),
        int.parse(s.group(5)!),
        int.parse(s.group(6)!),
      ),
      description: desc.isEmpty ? 'Transaksi BRI' : desc,
      amountCents: debit > 0 ? debit : credit,
      isCredit: debit == 0,
      balanceAfterCents: ParseUtils.enCents(amounts.group(3)!),
    );
  }
}
