import '../statement_models.dart';
import '../statement_parser.dart';
import 'parse_utils.dart';

/// Parser e-statement Bank Jago ("Monthly Statements") dengan multi-pocket.
///
/// Tiap kantong punya bagian sendiri:
/// ```
/// Main Pocket
/// Pocket ID 1093…
/// Pocket is created on 07 Apr 2024 . Currency In IDR.
/// Previous Balance 2.378.680,08
/// …
/// Closing Balance 7.410,22
/// Date & Time Source/Destination Transaction Details Notes Amount Balance
/// 01 Sep 2026
/// 00:28
/// <sumber/tujuan, detail, #ID…>
/// Pembelian Reksa Dana -300.000,00 2.078.680,08   ← [catatan] ±nominal saldo
/// ```
/// Hanya kantong IDR yang diimpor. "Movement between Pockets" ditandai
/// internal (tetap dihitung untuk validasi saldo, tidak diimpor).
class JagoParser implements StatementParser {
  @override
  BankCode get bank => BankCode.jago;

  static final _date = RegExp(r'^(\d{2}) ([A-Za-z]{3}) (\d{4})$');
  static final _time = RegExp(r'^(\d{2}):(\d{2})$');
  static final _amountTail = RegExp(
    '(?:^|\\s)([+-]${ParseUtils.id})\\s+(-?${ParseUtils.id})\\s*\$',
  );
  static final _currency = RegExp(r'Currency In ([A-Z]{3})');
  static final _prev = RegExp('^Previous Balance (-?${ParseUtils.id})\$');
  static final _close = RegExp('^Closing Balance (-?${ParseUtils.id})\$');
  static final _period = RegExp(r'Monthly Statements - ([A-Za-z]+) (\d{4})');
  static final _account = RegExp(r'^[^\n/]+/\s*(\d{10,16})', multiLine: true);

  static bool _noise(String l) =>
      l.startsWith('Monthly Statements -') ||
      l.startsWith('PT Bank Jago Tbk') ||
      l.startsWith('member of Indonesia Deposit') ||
      l == 'www.jago.com' ||
      l.startsWith('Date & Time Source');

  @override
  ParsedStatement parse(String text) {
    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && !_noise(l))
        .toList();

    final rows = <ParsedRow>[];
    var opening = 0;
    var closing = 0;
    var pocketCount = 0;
    String? pocket;
    var pocketIsIdr = false;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];

      // Awal bagian kantong.
      if (i + 1 < lines.length && lines[i + 1].startsWith('Pocket ID ')) {
        pocket = line;
        final cur = i + 2 < lines.length
            ? _currency.firstMatch(lines[i + 2])
            : null;
        pocketIsIdr = cur?.group(1) == 'IDR';
        if (pocketIsIdr) {
          pocketCount++;
          for (var j = i + 2; j < i + 8 && j < lines.length; j++) {
            final p = _prev.firstMatch(lines[j]);
            if (p != null) opening += ParseUtils.idCents(p.group(1)!);
            final c = _close.firstMatch(lines[j]);
            if (c != null) closing += ParseUtils.idCents(c.group(1)!);
          }
        }
        i += 1;
        continue;
      }

      if (pocket == null || !pocketIsIdr) continue;
      final d = _date.firstMatch(line);
      if (d == null || i + 1 >= lines.length) continue;
      final t = _time.firstMatch(lines[i + 1]);
      if (t == null) continue;
      final month = ParseUtils.monthFromShort(d.group(2)!);
      if (month == null) continue;

      // Kumpulkan isi sampai baris nominal.
      final body = <String>[];
      var j = i + 2;
      RegExpMatch? amt;
      for (; j < lines.length; j++) {
        if (_date.hasMatch(lines[j]) ||
            lines[j + 1 < lines.length ? j + 1 : j].startsWith('Pocket ID ')) {
          break;
        }
        amt = _amountTail.firstMatch(lines[j]);
        if (amt != null) {
          final note = lines[j].substring(0, amt.start).trim();
          if (note.isNotEmpty) body.add(note);
          break;
        }
        body.add(lines[j]);
      }
      if (amt == null) continue;
      i = j;

      final signed = ParseUtils.idCents(amt.group(1)!);
      if (signed == 0) continue;
      final internal = body.any((l) => l.contains('Movement between Pockets'));
      final desc = body
          .where((l) => !l.startsWith('#ID'))
          .map(ParseUtils.clean)
          .where((l) => l.isNotEmpty)
          .join(' · ');
      rows.add(
        ParsedRow(
          date: DateTime(
            int.parse(d.group(3)!),
            month,
            int.parse(d.group(1)!),
            int.parse(t.group(1)!),
            int.parse(t.group(2)!),
          ),
          description: desc.isEmpty ? 'Transaksi Jago' : desc,
          amountCents: signed.abs(),
          isCredit: signed > 0,
          balanceAfterCents: ParseUtils.idCents(amt.group(2)!),
          pocket: pocket,
          isInternal: internal,
        ),
      );
    }

    if (pocketCount == 0) {
      throw StatementParseException('Kantong Jago (IDR) tidak ditemukan.');
    }
    final acc = _account.firstMatch(text)?.group(1);
    final per = _period.firstMatch(text);
    final pm = per == null ? null : ParseUtils.monthFromShort(per.group(1)!);
    final py = per == null ? null : int.parse(per.group(2)!);
    return ParsedStatement(
      bank: bank,
      openingBalanceCents: opening,
      closingBalanceCents: closing,
      rows: rows,
      accountNumberMasked: acc == null ? null : ParseUtils.maskAccount(acc),
      periodStart: pm == null ? null : DateTime(py!, pm, 1),
      periodEnd: pm == null ? null : DateTime(py!, pm + 1, 0),
    );
  }
}
