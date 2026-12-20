import '../statement_models.dart';
import '../statement_parser.dart';
import 'parse_utils.dart';

/// Parser e-statement generik untuk bank yang belum punya parser khusus
/// (Mandiri, BNI, BSI, CIMB, Permata, dst.) sekaligus fallback bila parser
/// khusus gagal.
///
/// Prinsip: baris mutasi diawali tanggal; nominal & saldo diambil dari angka
/// di akhir baris. Arah (debit/kredit) diputuskan **secara eksak** dengan
/// saldo berjalan (`saldoSebelum ± nominal == saldoSesudah`), sehingga tidak
/// bergantung pada urutan kolom tiap bank. Bila saldo tidak tersedia, dipakai
/// penanda `DB/CR/D/K`, tanda `-`/`+`, urutan kolom di header, lalu kata kunci.
class GenericStatementParser implements StatementParser {
  GenericStatementParser([this.bank = BankCode.other]);

  @override
  final BankCode bank;

  static RegExp _re(String p) => RegExp(p, caseSensitive: false);

  static final _openingKw = _re(
    r'saldo\s+awal|opening\s+balance|previous\s+balance|beginning\s+balance|'
    r'saldo\s+sebelumnya|brought\s+forward',
  );
  static final _closingKw = _re(
    r'saldo\s+akhir|closing\s+balance|ending\s+balance|saldo\s+penutupan|'
    r'carried\s+forward',
  );
  static final _stopKw = _re(
    r'^(?:saldo\s+(?:awal|akhir)|(?:opening|closing|previous|beginning)\s+balance|ending\s+balance|total\b|jumlah\b|'
    r'mutasi\s+(?:cr|db|debe?t|kredit)\b|bersambung|continued)',
  );
  static final _pageNoise = _re(r'^(?:halaman|page|hal\.?)\s*:?\s*\d+');
  static final _headerWord = _re(
    r'\b(?:tanggal|tgl|date|keterangan|uraian|deskripsi|description|details|'
    r'debit|debet|kredit|credit|saldo|balance|mutasi|nominal|amount)\b',
  );
  static final _debitCol = _re(r'debit|debet|dana\s+keluar|withdrawal');
  static final _creditCol = _re(r'kredit|credit|dana\s+masuk|deposit');
  static final _creditHint = _re(
    r'\b(?:cr|kredit|credit|masuk|setoran|setor|bunga|terima|incoming|'
    r'refund|gaji|dari|from)\b',
  );
  static final _periodKw = _re(
    r'periode|period|statement\s+date|tanggal\s+laporan',
  );
  static final _account = _re(
    r'(?:no\.?\s*(?:rek(?:ening)?|account|acc)|nomor\s+rekening|'
    r'account\s+(?:no|number))\.?\s*[:.]?\s*(\d[\d\-\s]{6,24}\d)',
  );
  static final _year = RegExp(r'\b(20\d{2})\b');

  static final _dateStart = RegExp(
    r'^(?:(\d{4})-(\d{1,2})-(\d{1,2})'
    r'|(\d{1,2})[/.\-](\d{1,2})(?:[/.\-](\d{4}|\d{2}))?'
    r'|(\d{1,2})[\s\-]([A-Za-z]{3,9})\.?(?:(?:\s+|,\s*|-)(\d{4})|-(\d{2}))?)'
    r'(?=\s|$)',
  );
  static final _fullDate = RegExp(
    r'(?<!\d)(?:(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4})'
    r'|(\d{1,2})[\s\-]([A-Za-z]{3,9})\.?[\s\-](\d{4}))(?!\d)',
  );
  static final _monthYear = RegExp(r'\b([A-Za-z]{3,9})\s+(\d{4})\b');
  static final _leadingDatesTimes = RegExp(
    r'^(?:(?:\d{1,2}[/.\-]\d{1,2}(?:[/.\-]\d{2,4})?|\d{1,2}:\d{2}(?::\d{2})?'
    r'|\d{1,2}\s+[A-Za-z]{3}\s+\d{4}|WIB)\s*)+',
  );
  static final _timeOnly = RegExp(r'^\d{1,2}:\d{2}(?::\d{2})?(?:\s*WIB)?$');

  static const _fullMonths = {
    'JANUARI': 1,
    'JANUARY': 1,
    'FEBRUARI': 2,
    'FEBRUARY': 2,
    'MARET': 3,
    'MARCH': 3,
    'APRIL': 4,
    'MEI': 5,
    'MAY': 5,
    'JUNI': 6,
    'JUNE': 6,
    'JULI': 7,
    'JULY': 7,
    'AGUSTUS': 8,
    'AUGUST': 8,
    'SEPTEMBER': 9,
    'SEPT': 9,
    'OKTOBER': 10,
    'OCTOBER': 10,
    'NOVEMBER': 11,
    'DESEMBER': 12,
    'DECEMBER': 12,
  };

  static int? _month(String word) {
    final u = word.toUpperCase();
    final full = _fullMonths[u];
    if (full != null) return full;
    return u.length == 3 ? ParseUtils.monthFromShort(u) : null;
  }

  // ---------------------------------------------------------------- angka --

  late bool _idStyle;
  late RegExp _amount;

  List<_Tok> _tokens(String line) => [
    for (final m in _amount.allMatches(line))
      _Tok.from(m, _idStyle ? ParseUtils.idCents : ParseUtils.enCents),
  ];

  static bool _detectIdStyle(String text) {
    int count(String p) => RegExp(p).allMatches(text).length;
    final id = count(r'\d,\d{2}(?!\d)');
    final en = count(r'\d\.\d{2}(?!\d)');
    if (id != en) return id > en;
    return count(r'\d\.\d{3}(?!\d)') > count(r'\d,\d{3}(?!\d)');
  }

  static RegExp _amountRe(bool id) {
    final core = id
        ? r'\d{1,3}(?:\.\d{3})+(?:,\d{1,2})?|\d+,\d{2}'
        : r'\d{1,3}(?:,\d{3})+(?:\.\d{1,2})?|\d+\.\d{2}';
    return RegExp(
      '(?<![\\w.,/:])([-+(])?\\s?(?:Rp\\.?\\s?|IDR\\s?)?($core)\\)?'
      '(?:\\s?(CR|DB|DR|Cr|Db|Dr|D|K|C))?(?![\\w.,/:])',
    );
  }

  // ---------------------------------------------------------------- parse --

  @override
  ParsedStatement parse(String text) {
    _idStyle = _detectIdStyle(text);
    _amount = _amountRe(_idStyle);

    final lines = text
        .split('\n')
        .map((l) => l.replaceAll('\r', '').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    var opening = _summaryValue(lines, _openingKw, first: true);
    final closingSummary = _summaryValue(lines, _closingKw, first: false);
    final debitFirst = _debitColumnFirst(lines);
    final (periodStart, periodEnd) = _period(lines);
    final defaultYear =
        periodStart?.year ??
        int.tryParse(_year.firstMatch(text)?.group(1) ?? '') ??
        DateTime.now().year;

    int yearFor(int month) {
      if (periodStart != null &&
          periodEnd != null &&
          periodEnd.year > periodStart.year &&
          month < periodStart.month) {
        return periodEnd.year;
      }
      if (periodStart != null && periodStart.month == 1 && month == 12) {
        return periodStart.year - 1;
      }
      return defaultYear;
    }

    final rows = <ParsedRow>[];
    int? prev = opening;
    int? lastBalance;
    _Block? block;

    void flush() {
      final b = block;
      block = null;
      if (b == null) return;
      final best = _bestAmountLine(b.lines);
      if (best == null) return;
      final toks = _tokens(b.lines[best]);
      final desc = _description(b.lines, best, toks);

      if (_openingKw.hasMatch(desc) || _closingKw.hasMatch(desc)) {
        if (_openingKw.hasMatch(desc) && opening == null && rows.isEmpty) {
          opening = toks.last.signedValue;
          prev = opening;
        }
        return;
      }

      final r = _resolve(toks, prev, desc, debitFirst);
      if (r == null) return;
      if (prev == null && rows.isEmpty && r.balance != null) {
        opening = r.balance! + (r.credit ? -r.amount : r.amount);
      }
      if (r.balance != null) {
        prev = r.balance;
        lastBalance = r.balance;
      } else if (prev != null) {
        prev = prev! + (r.credit ? r.amount : -r.amount);
      }
      final year = b.year ?? yearFor(b.month);
      rows.add(
        ParsedRow(
          date: DateTime(year, b.month, b.day),
          description: desc.isEmpty ? 'Transaksi ${bank.label}' : desc,
          amountCents: r.amount,
          isCredit: r.credit,
          balanceAfterCents: r.balance,
        ),
      );
    }

    for (final line in lines) {
      if (_pageNoise.hasMatch(line) || _isTableHeader(line)) continue;
      if (_stopKw.hasMatch(line)) {
        flush();
        continue;
      }
      final d = _rowDate(line);
      if (d != null) {
        flush();
        block = d;
        continue;
      }
      final b = block;
      if (b == null) continue;
      // Batasi ekor blok agar disclaimer di akhir halaman tidak ikut.
      if (line.length > 90 || b.tailAfterAmount >= 3) continue;
      b.lines.add(line);
      if (_tokens(line).isNotEmpty) {
        b.tailAfterAmount = 0;
      } else if (_bestAmountLine(b.lines) != null) {
        b.tailAfterAmount++;
      }
    }
    flush();

    if (rows.isEmpty) {
      throw StatementParseException(
        'Tidak ada transaksi yang terbaca dari e-statement ${bank.label}. '
        'Pastikan file asli dari bank (bukan hasil scan/foto).',
      );
    }

    final dates = rows.map((r) => r.date).toList()..sort();
    final closing = closingSummary ?? lastBalance ?? prev ?? 0;
    final acc = _account
        .firstMatch(text)
        ?.group(1)
        ?.replaceAll(RegExp(r'\D'), '');
    return ParsedStatement(
      bank: bank,
      openingBalanceCents: opening ?? 0,
      closingBalanceCents: closing,
      rows: rows,
      accountNumberMasked: acc == null || acc.length < 8
          ? null
          : ParseUtils.maskAccount(acc),
      periodStart: periodStart ?? dates.first,
      periodEnd: periodEnd ?? dates.last,
    );
  }

  // -------------------------------------------------------------- helpers --

  bool _isTableHeader(String line) =>
      _tokens(line).isEmpty && _headerWord.allMatches(line).length >= 3;

  /// Tanggal di awal baris → blok mutasi baru (tanggal valid saja).
  _Block? _rowDate(String line) {
    final m = _dateStart.firstMatch(line);
    if (m == null) return null;
    int day;
    int? month;
    int? year;
    if (m.group(1) != null) {
      year = int.parse(m.group(1)!);
      month = int.parse(m.group(2)!);
      day = int.parse(m.group(3)!);
    } else if (m.group(4) != null) {
      day = int.parse(m.group(4)!);
      month = int.parse(m.group(5)!);
      final y = m.group(6);
      if (y != null) year = y.length == 2 ? 2000 + int.parse(y) : int.parse(y);
    } else {
      day = int.parse(m.group(7)!);
      month = _month(m.group(8)!);
      final y = m.group(9) ?? m.group(10);
      if (y != null) year = y.length == 2 ? 2000 + int.parse(y) : int.parse(y);
    }
    if (month == null || month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    final rest = line
        .substring(m.end)
        .trim()
        .replaceFirst(_leadingDatesTimes, '')
        .trim();
    return _Block(day, month, year, [rest]);
  }

  int? _bestAmountLine(List<String> lines) {
    int? best;
    var most = 0;
    for (var i = 0; i < lines.length; i++) {
      final n = _tokens(lines[i]).length;
      if (n > 0 && n >= most) {
        best = i;
        most = n;
      }
    }
    return best;
  }

  String _description(List<String> lines, int best, List<_Tok> toks) {
    final parts = <String>[];
    for (var i = 0; i < lines.length; i++) {
      var l = lines[i];
      if (i == best) {
        for (final t in toks.reversed) {
          l = l.replaceRange(t.start, t.end, ' ');
        }
      }
      if (_timeOnly.hasMatch(l)) continue;
      parts.add(l);
    }
    return ParseUtils.clean(
      parts.join(' ').replaceAll(RegExp(r'(?:^|\s)(?:DB|CR|D|K)(?=\s|$)'), ' '),
    );
  }

  ({int amount, bool credit, int? balance})? _resolve(
    List<_Tok> t,
    int? prev,
    String desc,
    bool debitFirst,
  ) {
    if (t.isEmpty) return null;
    bool hint() => _creditHint.hasMatch(desc);

    // 1. Saldo berjalan — eksak, tak bergantung urutan kolom.
    if (prev != null && t.length >= 2) {
      final bal = t.last.signedValue;
      for (var i = t.length - 2; i >= 0; i--) {
        final c = t[i].cents;
        if (c == 0) continue;
        if (prev + c == bal) return (amount: c, credit: true, balance: bal);
        if (prev - c == bal) return (amount: c, credit: false, balance: bal);
      }
    }

    // 2. Hanya nominal, tanpa saldo.
    if (t.length == 1) {
      final a = t.single;
      if (a.cents == 0) return null;
      return (
        amount: a.cents,
        credit: a.dir != 0 ? a.dir > 0 : hint(),
        balance: null,
      );
    }

    // 3. Nominal + saldo: penanda, kolom debit/kredit, lalu kata kunci.
    final bal = t.last.signedValue;
    final rest = t.sublist(0, t.length - 1);
    final marked = rest.where((x) => x.dir != 0 && x.cents > 0);
    if (marked.isNotEmpty) {
      final a = marked.last;
      return (amount: a.cents, credit: a.dir > 0, balance: bal);
    }
    if (rest.length >= 2) {
      final a = rest[rest.length - 2];
      final b = rest.last;
      if (a.cents == 0 && b.cents > 0) {
        return (amount: b.cents, credit: debitFirst, balance: bal);
      }
      if (b.cents == 0 && a.cents > 0) {
        return (amount: a.cents, credit: !debitFirst, balance: bal);
      }
    }
    final a = rest.lastWhere((x) => x.cents > 0, orElse: () => rest.last);
    if (a.cents == 0) return null;
    return (amount: a.cents, credit: hint(), balance: bal);
  }

  /// Nilai ringkasan setelah kata kunci; bila baris hanya label (mis. header
  /// "Saldo Awal  Debet  Kredit  Saldo Akhir"), ambil dari baris angka
  /// berikutnya: kolom pertama untuk saldo awal, terakhir untuk saldo akhir.
  int? _summaryValue(List<String> lines, RegExp kw, {required bool first}) {
    for (var i = 0; i < lines.length; i++) {
      final m = kw.firstMatch(lines[i]);
      if (m == null) continue;
      final after = _tokens(lines[i]).where((t) => t.start >= m.end);
      if (after.isNotEmpty) return after.first.signedValue;
      for (var j = i + 1; j < lines.length && j <= i + 3; j++) {
        final toks = _tokens(lines[j]);
        if (toks.isEmpty) continue;
        if (_rowDate(lines[j]) != null) break;
        return (first ? toks.first : toks.last).signedValue;
      }
    }
    return null;
  }

  bool _debitColumnFirst(List<String> lines) {
    for (final l in lines) {
      final d = _debitCol.firstMatch(l);
      final c = _creditCol.firstMatch(l);
      if (d != null && c != null) return d.start < c.start;
    }
    return true;
  }

  (DateTime?, DateTime?) _period(List<String> lines) {
    for (var i = 0; i < lines.length; i++) {
      if (!_periodKw.hasMatch(lines[i])) continue;
      final scope = [
        lines[i],
        if (i + 1 < lines.length) lines[i + 1],
      ].join(' ');
      final dates = [for (final m in _fullDate.allMatches(scope)) ?_dateOf(m)];
      if (dates.length >= 2) return (dates.first, dates[1]);
      for (final m in _monthYear.allMatches(scope)) {
        final month = _month(m.group(1)!);
        if (month == null) continue;
        final y = int.parse(m.group(2)!);
        return (DateTime(y, month), DateTime(y, month + 1, 0));
      }
      if (dates.length == 1) return (dates.first, null);
    }
    return (null, null);
  }

  DateTime? _dateOf(RegExpMatch m) {
    final day = int.parse(m.group(1) ?? m.group(4)!);
    final month = m.group(2) != null
        ? int.parse(m.group(2)!)
        : _month(m.group(5)!);
    final year = int.parse(m.group(3) ?? m.group(6)!);
    if (month == null || month < 1 || month > 12) return null;
    return DateTime(year, month, day);
  }
}

class _Block {
  _Block(this.day, this.month, this.year, this.lines);
  final int day;
  final int month;
  final int? year;
  final List<String> lines;
  int tailAfterAmount = 0;
}

class _Tok {
  _Tok(this.start, this.end, this.cents, this.dir, {required this.negative});

  factory _Tok.from(RegExpMatch m, int Function(String) parse) {
    final sign = m.group(1);
    final marker = m.group(3)?.toUpperCase();
    final negative = sign == '-' || sign == '(';
    final dir = switch (marker) {
      'CR' || 'K' || 'C' => 1,
      'DB' || 'DR' || 'D' => -1,
      _ => negative ? -1 : (sign == '+' ? 1 : 0),
    };
    return _Tok(m.start, m.end, parse(m.group(2)!), dir, negative: negative);
  }

  final int start;
  final int end;
  final int cents;
  final int dir;
  final bool negative;

  int get signedValue => negative ? -cents : cents;
}
