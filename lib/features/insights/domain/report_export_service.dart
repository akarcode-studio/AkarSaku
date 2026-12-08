import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../../shared/data/default_categories.dart';
import '../../../shared/data/finance_state.dart';
import '../../../shared/models/category.dart';
import '../../../shared/models/transaction.dart';
import 'analytics_service.dart';

/// Generator Laporan PDF Bulanan (Syncfusion PDF) & Ekspor CSV (TASK 5.3).
abstract final class ReportExportService {
  /// Hasilkan file PDF Laporan Bulanan AkarSaku dalam bentuk bytes.
  /// Mematuhi [privacyMode]: jika aktif, semua nominal disamarkan `Rp ••••••`.
  static Future<Uint8List> generateMonthlyPdf({
    required FinanceState state,
    required int year,
    required int month,
    bool privacyMode = false,
  }) async {
    final doc = PdfDocument();
    final page = doc.pages.add();
    final g = page.graphics;
    final pageW = page.getClientSize().width;

    final titleFont = PdfStandardFont(
      PdfFontFamily.helvetica,
      18,
      style: PdfFontStyle.bold,
    );
    final h2Font = PdfStandardFont(
      PdfFontFamily.helvetica,
      13,
      style: PdfFontStyle.bold,
    );
    final bodyFont = PdfStandardFont(PdfFontFamily.helvetica, 10);
    final mutedBrush = PdfSolidBrush(PdfColor(100, 116, 139));
    final darkBrush = PdfSolidBrush(PdfColor(15, 23, 42));
    final emeraldBrush = PdfSolidBrush(PdfColor(16, 185, 129));

    String money(int amount) => privacyMode
        ? CurrencyFormatter.masked
        : CurrencyFormatter.format(amount);

    final analytics = AnalyticsService.compute(
      accounts: state.accounts,
      transactions: state.transactions,
      anchorNow: DateTime(year, month, 1),
      selectedYear: year,
      selectedMonth: month,
    );

    var y = 0.0;
    g.drawString(
      'AkarSaku - Laporan Keuangan Bulanan',
      titleFont,
      brush: emeraldBrush,
      bounds: Rect.fromLTWH(0, y, pageW, 24),
    );
    y += 26;

    final period = '${month.toString().padLeft(2, '0')}/$year';
    g.drawString(
      'Pemilik: ${state.profile.displayName}  |  Periode: $period',
      bodyFont,
      brush: mutedBrush,
      bounds: Rect.fromLTWH(0, y, pageW, 16),
    );
    y += 24;

    // Ringkasan Arus Kas
    g.drawString(
      'Ringkasan Arus Kas',
      h2Font,
      brush: darkBrush,
      bounds: Rect.fromLTWH(0, y, pageW, 18),
    );
    y += 20;
    final net = analytics.income - analytics.expense;
    for (final line in [
      'Total Pemasukan : ${money(analytics.income)}',
      'Total Pengeluaran : ${money(analytics.expense)}',
      'Selisih Bersih : ${money(net)}',
      'Kebutuhan : ${money(analytics.byGroup[SpendingGroup.needs] ?? 0)}',
      'Keinginan : ${money(analytics.byGroup[SpendingGroup.wants] ?? 0)}',
      'Tabungan : ${money(analytics.byGroup[SpendingGroup.savings] ?? 0)}',
    ]) {
      g.drawString(
        line,
        bodyFont,
        brush: darkBrush,
        bounds: Rect.fromLTWH(0, y, pageW, 15),
      );
      y += 16;
    }

    y += 12;
    g.drawString(
      'Kategori Pengeluaran Terbesar',
      h2Font,
      brush: darkBrush,
      bounds: Rect.fromLTWH(0, y, pageW, 18),
    );
    y += 20;
    if (analytics.topCategories.isEmpty) {
      g.drawString(
        'Belum ada pengeluaran pada periode ini.',
        bodyFont,
        brush: mutedBrush,
        bounds: Rect.fromLTWH(0, y, pageW, 16),
      );
      y += 18;
    } else {
      for (final e in analytics.topCategories.take(6)) {
        g.drawString(
          '- ${categoryById(e.key).name}: ${money(e.value)}',
          bodyFont,
          brush: darkBrush,
          bounds: Rect.fromLTWH(0, y, pageW, 15),
        );
        y += 16;
      }
    }

    // Tabel Transaksi (halaman otomatis lanjut bila panjang)
    y += 12;
    final monthTxs =
        state.transactions
            .where((t) => t.date.year == year && t.date.month == month)
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));

    if (monthTxs.isNotEmpty) {
      final grid = PdfGrid();
      grid.columns.add(count: 4);
      grid.headers.add(1);
      final header = grid.headers[0];
      header.cells[0].value = 'Tanggal';
      header.cells[1].value = 'Keterangan';
      header.cells[2].value = 'Kategori';
      header.cells[3].value = 'Nominal';
      header.style = PdfGridRowStyle(
        backgroundBrush: PdfSolidBrush(PdfColor(11, 60, 45)),
        textBrush: PdfBrushes.white,
        font: PdfStandardFont(
          PdfFontFamily.helvetica,
          9,
          style: PdfFontStyle.bold,
        ),
      );

      for (final tx in monthTxs) {
        final row = grid.rows.add();
        row.cells[0].value =
            '${tx.date.day.toString().padLeft(2, '0')}/${tx.date.month.toString().padLeft(2, '0')}/${tx.date.year}';
        row.cells[1].value = tx.title;
        row.cells[2].value = categoryById(tx.categoryId).name;
        row.cells[3].value = money(tx.signedAmount());
      }
      grid.style = PdfGridStyle(
        font: PdfStandardFont(PdfFontFamily.helvetica, 9),
        cellPadding: PdfPaddings(left: 4, right: 4, top: 3, bottom: 3),
      );
      grid.draw(page: page, bounds: Rect.fromLTWH(0, y, pageW, 0));
    }

    final bytes = await doc.save();
    doc.dispose();
    return Uint8List.fromList(bytes);
  }

  /// Ekspor daftar transaksi ke format CSV (RFC-4180).
  static String generateCsv(List<TransactionRecord> transactions) {
    final buf = StringBuffer()
      ..writeln(
        'Tanggal,Judul,Tipe,Kategori,Nominal,MataUang,TerverifikasiPDF',
      );
    final sorted = [...transactions]..sort((a, b) => b.date.compareTo(a.date));
    for (final tx in sorted) {
      final date =
          '${tx.date.year}-${tx.date.month.toString().padLeft(2, '0')}-${tx.date.day.toString().padLeft(2, '0')}';
      buf.writeln(
        [
          date,
          _csvEscape(tx.title),
          tx.type.wire,
          _csvEscape(categoryById(tx.categoryId).name),
          '${tx.signedAmount()}',
          tx.currency,
          tx.isVerifiedByPdf ? 'true' : 'false',
        ].join(','),
      );
    }
    return buf.toString();
  }

  static String _csvEscape(String s) {
    if (s.contains(',') || s.contains('"') || s.contains('\n')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }
}
