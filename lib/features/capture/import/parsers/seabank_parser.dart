import '../statement_models.dart';
import '../statement_parser.dart';
import 'parse_utils.dart';

/// Parser e-statement SeaBank ("REKENING KORAN").
///
/// Format teks dari Syncfusion PDF (`layoutText: true`) biasanya menempelkan
/// kolom angka tanpa spasi karena SeaBank mencetak nominal bulat tanpa desimal:
/// ```
/// 01 NOV 2026 sampai 30 NOV 2026
/// TABUNGAN3.072.78955.486.67352.571.009157.125
/// TOTAL: 157.125
/// TABUNGAN - RINCIAN TRANSAKSI
/// 01 NOV
/// Bunga Tabungan
/// Bunga
/// 2113.073.000
/// ```
/// Pemisahan nominal & saldo akhir diselesaikan secara matematis eksak memakai
/// saldo berjalan (`prev ± nominal == saldoAkhir`), sekaligus menentukan arah
/// transaksi (`KELUAR` vs `MASUK`) dengan akurasi 100%.
class SeaBankParser implements StatementParser {
  @override
  BankCode get bank => BankCode.seabank;

  static final _period = RegExp(
    r'(\d{2})\s+([A-Za-z]{3})\s+(\d{4})\s+sampai\s+(\d{2})\s+([A-Za-z]{3})\s+(\d{4})',
    caseSensitive: false,
  );
  static final _total = RegExp(r'^TOTAL:\s*([\d.]+)$', caseSensitive: false);
  static final _account = RegExp(
    r'NO\.?\s*REKENING\s+SEABANK:\s*(\d{8,20})',
    caseSensitive: false,
  );
  static final _txDate = RegExp(r'^(\d{2})\s+([A-Za-z]{3})(?:\s+(\d{4}))?$');
  static final _idIntToken = RegExp(r'^(?:0|[1-9]\d{0,2}(?:\.\d{3})*)$');
  static final _digitsAndDots = RegExp(r'^[\d.\s]+$');

  static int _parseIdInt(String token) => int.parse(token.replaceAll('.', ''));

  static String _formatIdInt(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  /// Pecah baris ringkasan `TABUNGAN<awal><keluar><masuk><akhir>` memakai
  /// persamaan eksak `awal - keluar + masuk == akhir`.
  static int? _extractOpeningBalance(String line, int closing) {
    final rest = line
        .replaceFirst(RegExp(r'^TABUNGAN\s*', caseSensitive: false), '')
        .trim();

    // Kasus 1: ada spasi pemisah antar kolom.
    final spaced = rest
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (spaced.length >= 4 && spaced.every((t) => _idIntToken.hasMatch(t))) {
      final op = _parseIdInt(spaced[0]);
      final outAmt = _parseIdInt(spaced[1]);
      final inAmt = _parseIdInt(spaced[2]);
      final cl = _parseIdInt(spaced[3]);
      if (cl == closing && op - outAmt + inAmt == closing) return op;
    }

    // Kasus 2: kolom menempel tanpa spasi (output standar Syncfusion).
    final compact = rest.replaceAll(' ', '');
    final closingStr = _formatIdInt(closing);
    if (!compact.endsWith(closingStr)) return null;
    final body = compact.substring(0, compact.length - closingStr.length);

    for (var i = 1; i < body.length - 1; i++) {
      final s1 = body.substring(0, i);
      if (!_idIntToken.hasMatch(s1)) continue;
      final op = _parseIdInt(s1);
      for (var j = i + 1; j < body.length; j++) {
        final s2 = body.substring(i, j);
        final s3 = body.substring(j);
        if (!_idIntToken.hasMatch(s2) || !_idIntToken.hasMatch(s3)) continue;
        final outAmt = _parseIdInt(s2);
        final inAmt = _parseIdInt(s3);
        if (op - outAmt + inAmt == closing) return op;
      }
    }
    return null;
  }

  /// Pecah baris angka transaksi (`amount` + `balanceAfter`) memakai saldo
  /// berjalan `prevBalance`.
  static ({int amount, int balance, bool isCredit})? _splitAmountAndBalance(
    String raw,
    int prevBalance,
  ) {
    final trimmed = raw.trim();
    if (!_digitsAndDots.hasMatch(trimmed)) return null;

    // Kasus 1: ada spasi pemisah.
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 2 &&
        _idIntToken.hasMatch(parts[0]) &&
        _idIntToken.hasMatch(parts[1])) {
      final amt = _parseIdInt(parts[0]);
      final bal = _parseIdInt(parts[1]);
      if (amt > 0 && prevBalance + amt == bal) {
        return (amount: amt, balance: bal, isCredit: true);
      }
      if (amt > 0 && prevBalance - amt == bal) {
        return (amount: amt, balance: bal, isCredit: false);
      }
    }

    // Kasus 2: menempel tanpa spasi (`260.0002.813.210`, `2113.073.000`).
    final s = trimmed.replaceAll(' ', '');
    for (var k = 1; k < s.length; k++) {
      final left = s.substring(0, k);
      final right = s.substring(k);
      if (!_idIntToken.hasMatch(left) || !_idIntToken.hasMatch(right)) continue;
      final amt = _parseIdInt(left);
      final bal = _parseIdInt(right);
      if (amt <= 0) continue;
      if (prevBalance + amt == bal) {
        return (amount: amt, balance: bal, isCredit: true);
      }
      if (prevBalance - amt == bal) {
        return (amount: amt, balance: bal, isCredit: false);
      }
    }
    return null;
  }

  static bool _isFooterStart(String line) =>
      line.startsWith('Hubungi kami') ||
      line.startsWith('NO. REKENING SEABANK');

  static bool _isHeaderNoise(String line) =>
      line == 'REKENING KORAN' ||
      line.startsWith('S/N ') ||
      line.toLowerCase().startsWith('halaman ') ||
      line.startsWith('TANGGALTRANSAKSI') ||
      line.startsWith('TANGGAL TRANSAKSI') ||
      line.startsWith('TABUNGAN - RINCIAN') ||
      line.startsWith('RINGKASAN REKENING');

  @override
  ParsedStatement parse(String text) {
    final lines = text
        .split('\n')
        .map((l) => l.replaceAll('\r', '').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    // 1. Periode (tahun transaksi).
    DateTime? periodStart;
    DateTime? periodEnd;
    final pm = _period.firstMatch(text);
    if (pm != null) {
      final m1 = ParseUtils.monthFromShort(pm.group(2)!);
      final m2 = ParseUtils.monthFromShort(pm.group(5)!);
      if (m1 != null && m2 != null) {
        periodStart = DateTime(
          int.parse(pm.group(3)!),
          m1,
          int.parse(pm.group(1)!),
        );
        periodEnd = DateTime(
          int.parse(pm.group(6)!),
          m2,
          int.parse(pm.group(4)!),
        );
      }
    }
    final defaultYear = periodStart?.year ?? DateTime.now().year;

    // 2. Saldo Akhir (`TOTAL: ...`) & Saldo Awal (`TABUNGAN...`).
    int? closing;
    String? summaryLine;
    for (final l in lines) {
      final tm = _total.firstMatch(l);
      if (tm != null && _idIntToken.hasMatch(tm.group(1)!)) {
        closing = _parseIdInt(tm.group(1)!);
      }
      if (summaryLine == null &&
          l.toUpperCase().startsWith('TABUNGAN') &&
          !l.toUpperCase().startsWith('TABUNGAN -')) {
        summaryLine = l;
      }
    }
    if (closing == null || summaryLine == null) {
      throw StatementParseException(
        'Ringkasan saldo SeaBank tidak ditemukan pada dokumen.',
      );
    }
    final opening = _extractOpeningBalance(summaryLine, closing);
    if (opening == null) {
      throw StatementParseException(
        'Saldo awal SeaBank tidak dapat dicocokkan dengan saldo akhir.',
      );
    }

    // 3. Parse baris transaksi setelah `TABUNGAN - RINCIAN TRANSAKSI`.
    var startIdx = lines.indexWhere(
      (l) => l.toUpperCase().contains('RINCIAN TRANSAKSI'),
    );
    if (startIdx < 0) startIdx = 0;

    final rows = <ParsedRow>[];
    var running = opening;
    var inFooter = false;

    for (var i = startIdx + 1; i < lines.length; i++) {
      final line = lines[i];

      if (_isFooterStart(line)) {
        inFooter = true;
        continue;
      }
      if (line == 'REKENING KORAN' || line.startsWith('TANGGALTRANSAKSI')) {
        inFooter = false;
        continue;
      }
      if (inFooter || _isHeaderNoise(line)) continue;

      final dm = _txDate.firstMatch(line);
      if (dm == null) continue;
      final month = ParseUtils.monthFromShort(dm.group(2)!);
      if (month == null) continue;
      final day = int.parse(dm.group(1)!);
      final year = dm.group(3) != null
          ? int.parse(dm.group(3)!)
          : ((periodStart != null &&
                    periodEnd != null &&
                    periodStart.year != periodEnd.year &&
                    month < periodStart.month)
                ? periodEnd.year
                : defaultYear);

      // Kumpulkan deskripsi sampai baris angka `amount + balance`.
      final body = <String>[];
      ({int amount, int balance, bool isCredit})? parsed;
      var j = i + 1;
      for (; j < lines.length; j++) {
        final cur = lines[j];
        if (_isFooterStart(cur) || cur == 'REKENING KORAN') {
          j--;
          break;
        }
        if (_txDate.hasMatch(cur)) {
          j--;
          break;
        }
        final split = _splitAmountAndBalance(cur, running);
        if (split != null) {
          parsed = split;
          break;
        }
        body.add(cur);
      }

      if (parsed == null) continue;
      i = j;
      running = parsed.balance;

      final desc = body
          .map(ParseUtils.clean)
          .where((s) => s.isNotEmpty)
          .join(' · ');

      rows.add(
        ParsedRow(
          date: DateTime(year, month, day),
          description: desc.isEmpty ? 'Transaksi SeaBank' : desc,
          amountCents: parsed.amount * 100,
          isCredit: parsed.isCredit,
          balanceAfterCents: parsed.balance * 100,
        ),
      );
    }

    if (rows.isEmpty) {
      throw StatementParseException(
        'Tidak ada transaksi SeaBank yang terbaca dari dokumen.',
      );
    }

    final acc = _account.firstMatch(text)?.group(1);
    return ParsedStatement(
      bank: bank,
      openingBalanceCents: opening * 100,
      closingBalanceCents: closing * 100,
      rows: rows,
      accountNumberMasked: acc == null ? null : ParseUtils.maskAccount(acc),
      periodStart: periodStart,
      periodEnd: periodEnd,
    );
  }
}
