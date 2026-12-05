import '../statement_models.dart';
import '../statement_parser.dart';
import 'parse_utils.dart';

/// Parser e-statement BCA (Rekening Tahapan, format "Laporan Mutasi Rekening").
///
/// Struktur (hasil ekstraksi teks Syncfusion):
/// ```
/// PERIODE : SEPTEMBER 2026
/// TANGGAL KETERANGAN CBG MUTASI SALDO
/// 01/09 SALDO AWAL 72,172.70
/// 03/09 TRSF E-BANKING CR 0309/FTSCY/WS95031
/// <keterangan lanjutan…>
/// 2,000,000.00 2,072,172.70          ← mutasi [DB] [saldo]
/// 04/09 BIAYA ADM 0998 15,000.00 DB 56,097.70
/// Bersambung ke halaman berikut
/// …
/// SALDO AWAL : 72,172.70
/// MUTASI CR : 13,147,250.00 16
/// MUTASI DB : 13,169,075.00 16
/// SALDO AKHIR : 50,347.70
/// ```
class BcaParser implements StatementParser {
  @override
  BankCode get bank => BankCode.bca;

  static final _period = RegExp(r'PERIODE\s*:\s*([A-Za-z]+)\s+(\d{4})');
  static final _account = RegExp(r'NO\.\s*REKENING\s*:\s*(\d+)');
  static final _tableHeader = RegExp(r'^TANGGAL\s+KETERANGAN');
  static final _rowStart = RegExp(r'^(\d{2})/(\d{2})(?:\s+(.*))?$');
  static final _amountTail = RegExp(
    '(?:^|\\s)(${ParseUtils.en})(\\s+DB)?(?:\\s+(-?${ParseUtils.en}))?\\s*\$',
  );
  static final _rawAmount = RegExp(r'(?<=^|\s)\d{4,}\.\d{2}(?=\s|$)');
  static final _openingFooter = RegExp(
    'SALDO AWAL\\s*:\\s*(-?${ParseUtils.en})',
  );
  static final _closingFooter = RegExp(
    'SALDO AKHIR\\s*:\\s*(-?${ParseUtils.en})',
  );

  @override
  ParsedStatement parse(String text) {
    final period = _period.firstMatch(text);
    if (period == null) {
      throw StatementParseException('Periode BCA tidak ditemukan.');
    }
    final periodMonth = ParseUtils.monthFromIndonesian(period.group(1)!);
    final periodYear = int.parse(period.group(2)!);
    if (periodMonth == null) {
      throw StatementParseException('Bulan periode BCA tidak dikenali.');
    }

    final opening = _openingFooter.firstMatch(text);
    final closing = _closingFooter.firstMatch(text);
    if (opening == null || closing == null) {
      throw StatementParseException('Ringkasan saldo BCA tidak ditemukan.');
    }

    final rows = <ParsedRow>[];
    var inTable = false;
    List<String>? block;

    void flush() {
      final b = block;
      block = null;
      if (b == null) return;
      final row = _parseBlock(b, periodYear, periodMonth);
      if (row != null) rows.add(row);
    }

    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (_tableHeader.hasMatch(line)) {
        inTable = true;
        continue;
      }
      if (line.startsWith('Bersambung ke halaman') ||
          line.startsWith('SALDO AWAL :')) {
        flush();
        inTable = false;
        continue;
      }
      if (!inTable) continue;
      if (_rowStart.hasMatch(line)) {
        flush();
        block = [line];
      } else {
        block?.add(line);
      }
    }
    flush();

    final acc = _account.firstMatch(text)?.group(1);
    return ParsedStatement(
      bank: bank,
      openingBalanceCents: ParseUtils.enCents(opening.group(1)!),
      closingBalanceCents: ParseUtils.enCents(closing.group(1)!),
      rows: rows,
      accountNumberMasked: acc == null ? null : ParseUtils.maskAccount(acc),
      periodStart: DateTime(periodYear, periodMonth, 1),
      periodEnd: DateTime(periodYear, periodMonth + 1, 0),
    );
  }

  ParsedRow? _parseBlock(List<String> lines, int year, int periodMonth) {
    final start = _rowStart.firstMatch(lines.first)!;
    final day = int.parse(start.group(1)!);
    final month = int.parse(start.group(2)!);
    final first = start.group(3) ?? '';
    if (first.startsWith('SALDO AWAL')) return null;

    // Cari baris mutasi dari bawah.
    final content = [first, ...lines.skip(1)];
    for (var i = content.length - 1; i >= 0; i--) {
      final m = _amountTail.firstMatch(content[i]);
      if (m == null) continue;
      final cents = ParseUtils.enCents(m.group(1)!);
      if (cents <= 0) return null;
      final desc = [
        ...content.take(i),
        content[i].substring(0, m.start),
        ...content.skip(i + 1),
      ].where((s) => s.trim().isNotEmpty).join(' ');
      // Periode Januari bisa berisi transaksi Desember tahun lalu.
      final y = (month == 12 && periodMonth == 1) ? year - 1 : year;
      return ParsedRow(
        date: DateTime(y, month, day),
        // Buang angka mentah tanpa pemisah ribuan (mis. `2000000.00`).
        description: ParseUtils.clean(desc.replaceAll(_rawAmount, ' ')),
        amountCents: cents,
        isCredit: m.group(2) == null,
        balanceAfterCents: m.group(3) == null
            ? null
            : ParseUtils.enCents(m.group(3)!),
      );
    }
    return null;
  }
}
