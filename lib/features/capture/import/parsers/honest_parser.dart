import '../statement_models.dart';
import '../statement_parser.dart';
import 'parse_utils.dart';

/// Parser tagihan kartu kredit Honest (PT Honest Financial Technologies).
///
/// Hasil ekstraksi Syncfusion menempelkan kolom tanpa spasi, dan PDF-nya
/// membawa lapisan teks template tersembunyi (data contoh 2021, angka format
/// titik `1.500`) yang ikut terbaca:
/// ```
/// 05/05/202106/05/2021Payment-5.621.500           ← template, diabaikan
/// Rp 0Rp 1,407,989Rp 0Rp 91,378Rp 0Rp 1,499,367   ← ringkasan akun
/// 27/07/202629/07/2026BP AKR KALIDERES ID54,928    ← tgl trx, tgl catat, ket, jumlah
/// XXX 30.16 x XXX 18,338                           ← info kurs (opsional)
/// ```
/// Nominal positif = belanja/biaya (debit), negatif = pembayaran/kredit.
/// Saldo kartu kredit negatif (utang): saldo awal = −Tagihan Sebelumnya,
/// saldo akhir = −Total Tagihan.
class HonestParser implements StatementParser {
  @override
  BankCode get bank => BankCode.honest;

  // Nominal format Inggris saja (`54,928`); angka template (`1.500`) tidak cocok.
  static const _amount = r'-?\d{1,3}(?:,\d{3})*(?:\.\d{2})?';
  static final _row = RegExp(
    r'^(\d{2})/(\d{2})/(\d{4})\s*\d{2}/\d{2}/\d{4}\s*(.*?)\s*'
    '(?<![.,])($_amount)\$',
  );
  static final _fx = RegExp(r'^[A-Z]{3}\s+[\d.,]+\s*x\s*[A-Z]{3}\s+[\d.,]+$');
  static final _rp = RegExp('Rp\\s?($_amount)(?![\\d.,])');
  static final _rpOnly = RegExp('^Rp\\s?($_amount)\$');
  // `Rp 1,499,367Rp 91,37826 Agu 2026` → total, minimum, jatuh tempo.
  static final _due = RegExp(
    'Rp\\s?($_amount)\\s*Rp\\s?$_amount\\s*(\\d{1,2})\\s+([A-Za-z]{3,9})\\s+(\\d{4})',
  );

  /// Baris lebih tua dari ini terhadap transaksi terbaru = template.
  static const _maxCycleDays = 62;

  @override
  ParsedStatement parse(String text) {
    final lines = text
        .split('\n')
        .map((l) => l.replaceAll('\r', '').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final rows = <ParsedRow>[];
    for (var i = 0; i < lines.length; i++) {
      final m = _row.firstMatch(lines[i]);
      if (m == null) continue;
      final cents = ParseUtils.enCents(m.group(5)!);
      if (cents == 0) continue;
      var desc = ParseUtils.clean(m.group(4)!);
      if (i + 1 < lines.length && _fx.hasMatch(lines[i + 1])) {
        desc = '$desc (${lines[i + 1]})';
      }
      rows.add(
        ParsedRow(
          date: DateTime(
            int.parse(m.group(3)!),
            int.parse(m.group(2)!),
            int.parse(m.group(1)!),
          ),
          description: desc.isEmpty ? 'Transaksi Honest' : desc,
          amountCents: cents.abs(),
          isCredit: cents < 0,
        ),
      );
    }
    if (rows.isEmpty) {
      throw StatementParseException(
        'Tidak ada transaksi Honest yang terbaca dari dokumen.',
      );
    }

    final latest = rows
        .map((r) => r.date)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    rows.removeWhere((r) => latest.difference(r.date).inDays > _maxCycleDays);

    final summary = _summary(lines);
    final opening = summary == null ? 0 : -summary.previous;
    final closing = summary == null
        ? opening + rows.fold<int>(0, (s, r) => s + r.signedCents)
        : -summary.total;
    final earliest = rows
        .map((r) => r.date)
        .reduce((a, b) => a.isBefore(b) ? a : b);

    return ParsedStatement(
      bank: bank,
      openingBalanceCents: opening,
      closingBalanceCents: closing,
      rows: rows,
      periodStart: earliest,
      periodEnd: latest,
      creditLimitCents: summary == null ? null : _limit(lines, summary.total),
      dueDate: summary == null ? null : _dueDate(text, summary.total),
    );
  }

  /// "Limit Kredit" & "Sisa Limit Kredit" tercetak sebagai dua baris `Rp …`
  /// berurutan; pasangan yang benar memenuhi limit − sisa == total tagihan.
  static int? _limit(List<String> lines, int total) {
    for (var i = 0; i + 1 < lines.length; i++) {
      final a = _rpOnly.firstMatch(lines[i]);
      final b = _rpOnly.firstMatch(lines[i + 1]);
      if (a == null || b == null) continue;
      final limit = ParseUtils.enCents(a.group(1)!);
      if (limit - ParseUtils.enCents(b.group(1)!) == total) return limit;
    }
    return null;
  }

  static DateTime? _dueDate(String text, int total) {
    for (final m in _due.allMatches(text)) {
      if (ParseUtils.enCents(m.group(1)!) != total) continue;
      final month = ParseUtils.monthFromShort(m.group(3)!);
      if (month == null) continue;
      return DateTime(int.parse(m.group(4)!), month, int.parse(m.group(2)!));
    }
    return null;
  }

  /// Baris ringkasan: Tagihan Sebelumnya + Pembelanjaan − Pembayaran/Kredit
  /// + Biaya + Bunga = Total Tagihan (dalam sen).
  static ({int previous, int total})? _summary(List<String> lines) {
    for (final l in lines) {
      final v = [
        for (final m in _rp.allMatches(l)) ParseUtils.enCents(m.group(1)!),
      ];
      if (v.length == 6 && v[0] + v[1] - v[2] + v[3] + v[4] == v[5]) {
        return (previous: v[0], total: v[5]);
      }
    }
    return null;
  }
}
