import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/models/category.dart';
import '../../shared/providers/customization_provider.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/providers/privacy_mode_provider.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/widgets/privacy_amount_text.dart';
import '../../shared/widgets/screen_scaffold.dart';
import 'domain/analytics_service.dart';
import 'domain/encrypted_backup_service.dart';
import 'domain/leak_detector_service.dart';
import 'domain/report_export_service.dart';
import '../../shared/i18n/app_text.dart';

/// Layar 5: Bedah & Laporan (Fase 5.1 Analitik, 5.2 Bedah Bocor, 5.3 Laporan & Data).
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  int _tab = 0; // 0 = Analitik, 1 = Bedah Bocor, 2 = Laporan
  int? _selectedYear;
  int? _selectedMonth;
  int _cutPercent = 20;
  bool _busyExport = false;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(financeProvider);
    final now = ref.watch(clockProvider)();
    final analytics = AnalyticsService.compute(
      accounts: s.accounts,
      transactions: s.transactions,
      anchorNow: now,
      selectedYear: _selectedYear,
      selectedMonth: _selectedMonth,
    );

    return TabScreen(
      title: 'Bedah',
      children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Analitik')),
            ButtonSegment(value: 1, label: Text('Bocor')),
            ButtonSegment(value: 2, label: Text('Laporan')),
          ],
          selected: {_tab},
          onSelectionChanged: (v) {
            HapticFeedback.selectionClick();
            setState(() => _tab = v.first);
          },
        ),
        if (_tab == 0)
          _AnalyticsTab(
            analytics: analytics,
            targetRatio: ref.watch(
              customizationProvider.select((c) => c.targetRatio),
            ),
            onSelectMonth: (y, m) => setState(() {
              _selectedYear = y;
              _selectedMonth = m;
            }),
          )
        else if (_tab == 1)
          _LeakAuditTab(
            cutPercent: _cutPercent,
            onCutChanged: (v) => setState(() => _cutPercent = v),
          )
        else
          _ReportsTab(
            year: analytics.year,
            month: analytics.month,
            busy: _busyExport,
            onBusyChanged: (b) => setState(() => _busyExport = b),
          ),
      ],
    );
  }
}

// ───────────────────────── Sub-tab 1: Analitik (5.1) ─────────────────────────

class _AnalyticsTab extends StatelessWidget {
  const _AnalyticsTab({
    required this.analytics,
    required this.targetRatio,
    required this.onSelectMonth,
  });

  final MonthlyAnalytics analytics;
  final TargetBudgetRatio targetRatio;
  final void Function(int year, int month) onSelectMonth;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final expense = analytics.expense;
    final byGroup = analytics.byGroup;

    return Column(
      children: [
        // Filter Bulan
        if (analytics.availableMonths.length > 1) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (y, m) in analytics.availableMonths.take(12))
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text('${m.toString().padLeft(2, '0')}/$y'),
                      selected: y == analytics.year && m == analytics.month,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        onSelectMonth(y, m);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),
        ],

        // Pemasukan & Pengeluaran
        Row(
          children: [
            Expanded(
              child: BentoCard(
                title: 'Pemasukan',
                child: PrivacyAmountText(
                  analytics.income,
                  fit: true,
                  color: AppTokens.brandEmerald,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTokens.bentoGap),
            Expanded(
              child: BentoCard(
                title: 'Pengeluaran',
                child: PrivacyAmountText(
                  expense,
                  fit: true,
                  color: AppTokens.semanticRose,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.bentoGap),

        // Rasio Kebutuhan / Keinginan / Tabungan
        BentoCard(
          title: 'Rasio Kebutuhan / Keinginan / Tabungan',
          child: expense == 0
              ? Text(
                  'Belum ada pengeluaran pada bulan ini.',
                  style: TextStyle(color: t.textMuted),
                )
              : Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: SizedBox(
                        height: 12,
                        child: Row(
                          children: [
                            for (final (g, c) in [
                              (SpendingGroup.needs, AppTokens.brandEmerald),
                              (SpendingGroup.wants, AppTokens.semanticAmber),
                              (SpendingGroup.savings, const Color(0xFF0EA5E9)),
                            ])
                              if ((byGroup[g] ?? 0) > 0)
                                Expanded(
                                  flex: byGroup[g]!,
                                  child: ColoredBox(color: c),
                                ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Kebutuhan ${(byGroup[SpendingGroup.needs] ?? 0) * 100 ~/ expense}% (target ${targetRatio.needsPct}%)',
                          style: const TextStyle(fontSize: 12),
                        ),
                        Text(
                          'Keinginan ${(byGroup[SpendingGroup.wants] ?? 0) * 100 ~/ expense}% (target ${targetRatio.wantsPct}%)',
                          style: const TextStyle(fontSize: 12),
                        ),
                        Text(
                          'Tabungan ${(byGroup[SpendingGroup.savings] ?? 0) * 100 ~/ expense}% (target ${targetRatio.savingsPct}%)',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        const SizedBox(height: AppTokens.bentoGap),

        // Grafik Cashflow & Net Worth (6 bulan)
        BentoCard(
          title: 'Cashflow & Tren Net Worth (6 Bulan)',
          child: Column(
            children: [
              SizedBox(
                height: 130,
                width: double.infinity,
                child: CustomPaint(
                  painter: _CashflowNetWorthPainter(
                    points: analytics.cashflow6Months,
                    mutedColor: t.textMuted,
                    gridColor: t.borderSubtle,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (final p in analytics.cashflow6Months)
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          p.shortLabel,
                          style: TextStyle(color: t.textMuted, fontSize: 10),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                children: const [
                  _LegendDot(color: AppTokens.brandEmerald, label: 'Masuk'),
                  _LegendDot(color: AppTokens.semanticRose, label: 'Keluar'),
                  _LegendDot(color: Color(0xFF0EA5E9), label: 'Net Worth'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.bentoGap),

        // Heatmap 30 Hari
        BentoCard(
          title: 'Heatmap Pengeluaran 30 Hari',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: analytics.heatmap30Days.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 10,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemBuilder: (context, i) {
                  final d = analytics.heatmap30Days[i];
                  final color = switch (d.intensity) {
                    0 => t.borderSubtle,
                    1 => AppTokens.brandEmerald.withValues(alpha: 0.3),
                    2 => AppTokens.brandEmerald.withValues(alpha: 0.7),
                    3 => AppTokens.semanticAmber,
                    _ => AppTokens.semanticRose,
                  };
                  return Tooltip(
                    message: '${d.date.day}/${d.date.month}',
                    child: Container(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Hijau = ringan · Kuning = sedang · Merah = hari pengeluaran tertinggi',
                style: TextStyle(color: t.textMuted, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.bentoGap),

        // Kategori Terbesar
        BentoCard(
          title: 'Kategori Terbesar',
          child: analytics.topCategories.isEmpty
              ? Text(
                  'Belum ada transaksi pengeluaran bulan ini.',
                  style: TextStyle(color: t.textMuted, fontSize: 13),
                )
              : Column(
                  children: [
                    for (final e in analytics.topCategories.take(5))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: Icon(
                          categoryIcon(e.key),
                          color: AppTokens.brandEmerald,
                        ),
                        title: Text(categoryById(e.key).name),
                        trailing: PrivacyAmountText(
                          e.value,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 11)),
    ],
  );
}

class _CashflowNetWorthPainter extends CustomPainter {
  const _CashflowNetWorthPainter({
    required this.points,
    required this.mutedColor,
    required this.gridColor,
  });

  final List<MonthlyCashflowPoint> points;
  final Color mutedColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      gridPaint,
    );

    var maxBar = 1;
    var minNw = points.first.estimatedNetWorth;
    var maxNw = points.first.estimatedNetWorth;
    for (final p in points) {
      if (p.income > maxBar) maxBar = p.income;
      if (p.expense > maxBar) maxBar = p.expense;
      if (p.estimatedNetWorth < minNw) minNw = p.estimatedNetWorth;
      if (p.estimatedNetWorth > maxNw) maxNw = p.estimatedNetWorth;
    }

    final slotW = size.width / points.length;
    final barW = (slotW * 0.26).clamp(4.0, 14.0);
    final incPaint = Paint()..color = AppTokens.brandEmerald;
    final expPaint = Paint()..color = AppTokens.semanticRose;

    final nwPath = Path();
    final nwSpan = (maxNw - minNw).abs();

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final cx = slotW * (i + 0.5);

      final incH = (p.income / maxBar) * (size.height - 16);
      final expH = (p.expense / maxBar) * (size.height - 16);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - barW - 1, size.height - incH, barW, incH),
          const Radius.circular(3),
        ),
        incPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx + 1, size.height - expH, barW, expH),
          const Radius.circular(3),
        ),
        expPaint,
      );

      final nwRatio = nwSpan == 0
          ? 0.5
          : (p.estimatedNetWorth - minNw) / nwSpan;
      final nwY = size.height - 12 - nwRatio * (size.height - 24);
      if (i == 0) {
        nwPath.moveTo(cx, nwY);
      } else {
        nwPath.lineTo(cx, nwY);
      }
    }

    final linePaint = Paint()
      ..color = const Color(0xFF0EA5E9)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(nwPath, linePaint);
  }

  @override
  bool shouldRepaint(covariant _CashflowNetWorthPainter oldDelegate) =>
      oldDelegate.points != points;
}

// ──────────────────────── Sub-tab 2: Bedah Bocor (5.2) ────────────────────────

class _LeakAuditTab extends ConsumerWidget {
  const _LeakAuditTab({required this.cutPercent, required this.onCutChanged});

  final int cutPercent;
  final ValueChanged<int> onCutChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(financeProvider);
    final now = ref.watch(clockProvider)();
    final t = context.tokens;
    final report = LeakDetectorService.analyze(
      transactions: s.transactions,
      now: now,
    );
    final scenario = report.simulateCut(cutPercent);

    return Column(
      children: [
        // 1. Latte Factor
        BentoCard(
          title: 'Latte Factor (30 Hari Terakhir)',
          accent: report.latteFactors.isNotEmpty
              ? AppTokens.semanticAmber
              : null,
          child: report.latteFactors.isEmpty
              ? Text(
                  'Tidak ada kebocoran transaksi kecil berulang yang terdeteksi.',
                  style: TextStyle(color: t.textMuted, fontSize: 13),
                )
              : Column(
                  children: [
                    for (final f in report.latteFactors)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          '${categoryById(f.categoryId).name} (${f.count}×)',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Row(
                          children: [
                            Text(
                              'Proyeksi setahun: ',
                              style: TextStyle(
                                color: t.textMuted,
                                fontSize: 12,
                              ),
                            ),
                            Flexible(
                              child: PrivacyAmountText(
                                f.yearlyProjection,
                                compact: true,
                                color: AppTokens.semanticRose,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        trailing: PrivacyAmountText(
                          f.monthlyTotal,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: AppTokens.bentoGap),

        // 2. Kenaikan Langganan
        BentoCard(
          title: 'Kenaikan Langganan',
          accent: report.subscriptionHikes.isNotEmpty
              ? AppTokens.semanticRose
              : null,
          child: report.subscriptionHikes.isEmpty
              ? Text(
                  'Tidak ada kenaikan tagihan/langganan berulang yang terdeteksi.',
                  style: TextStyle(color: t.textMuted, fontSize: 13),
                )
              : Column(
                  children: [
                    for (final h in report.subscriptionHikes)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          h.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Naik dari siklus sebelumnya',
                          style: TextStyle(color: t.textMuted, fontSize: 12),
                        ),
                        trailing: PrivacyAmountText(
                          h.increaseAmount,
                          signed: true,
                          color: AppTokens.semanticRose,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: AppTokens.bentoGap),

        // 3. Pola Larut Malam & Mood
        BentoCard(
          title: 'Pola Larut Malam & Mood Impulsif',
          child: report.lateNightMood.count == 0
              ? Text(
                  'Belum ada transaksi larut malam (22:00–04:00) atau mood impulsif.',
                  style: TextStyle(color: t.textMuted, fontSize: 13),
                )
              : Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${report.lateNightMood.count} transaksi terdeteksi',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${report.lateNightMood.lateNightCount} larut malam · ${report.lateNightMood.impulsiveMoodCount} mood impulsif',
                            style: TextStyle(color: t.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    PrivacyAmountText(
                      report.lateNightMood.totalAmount,
                      color: AppTokens.semanticAmber,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: AppTokens.bentoGap),

        // 4. Slider Skenario Pemangkasan
        BentoCard(
          title: 'Slider Skenario Pemangkasan',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pangkas pengeluaran Keinginan sebesar $cutPercent%',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Slider(
                value: cutPercent.toDouble(),
                min: 0,
                max: 50,
                divisions: 10,
                label: '$cutPercent%',
                onChanged: (v) => onCutChanged(v.round()),
              ),
              _ImpactRow(
                label: 'Hemat per bulan',
                amount: scenario.monthlySaved,
                color: AppTokens.brandEmerald,
              ),
              const SizedBox(height: 4),
              _ImpactRow(
                label: 'Hemat per tahun',
                amount: scenario.yearlySaved,
                color: AppTokens.brandEmerald,
              ),
              const SizedBox(height: 4),
              _ImpactRow(
                label: 'Tambahan Jatah Harian',
                amount: scenario.dailyAllowanceBoost,
                color: const Color(0xFF0EA5E9),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ImpactRow extends StatelessWidget {
  const _ImpactRow({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
      PrivacyAmountText(
        amount,
        signed: amount > 0,
        color: color,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ],
  );
}

// ─────────────────────── Sub-tab 3: Laporan & Data (5.3) ───────────────────────

class _ReportsTab extends ConsumerWidget {
  const _ReportsTab({
    required this.year,
    required this.month,
    required this.busy,
    required this.onBusyChanged,
  });

  final int year;
  final int month;
  final bool busy;
  final ValueChanged<bool> onBusyChanged;

  Future<void> _exportPdf(BuildContext context, WidgetRef ref) async {
    onBusyChanged(true);
    try {
      final bytes = await ReportExportService.generateMonthlyPdf(
        state: ref.read(financeProvider),
        year: year,
        month: month,
        privacyMode: ref.read(privacyModeProvider),
      );
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Simpan Laporan PDF Bulanan',
        fileName:
            'AkarSaku_Laporan_${year}_${month.toString().padLeft(2, '0')}.pdf',
        bytes: bytes,
      );
      if (context.mounted && saved != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan PDF berhasil disimpan.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuat Laporan PDF.')),
        );
      }
    } finally {
      onBusyChanged(false);
    }
  }

  Future<void> _exportCsv(BuildContext context, WidgetRef ref) async {
    onBusyChanged(true);
    try {
      final csv = ReportExportService.generateCsv(
        ref.read(financeProvider).transactions,
      );
      final bytes = Uint8List.fromList(utf8.encode(csv));
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Simpan Ekspor CSV Transaksi',
        fileName:
            'AkarSaku_Transaksi_${year}_${month.toString().padLeft(2, '0')}.csv',
        bytes: bytes,
      );
      if (context.mounted && saved != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File CSV berhasil disimpan.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Gagal mengekspor CSV.')));
      }
    } finally {
      onBusyChanged(false);
    }
  }

  Future<String?> _askPassphrase(
    BuildContext context, {
    required String title,
  }) async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          autofocus: true,
          decoration: InputDecoration(
            labelText: context.str('Passphrase (minimal 6 karakter)'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return res;
  }

  Future<void> _exportEncryptedBackup(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final pass = await _askPassphrase(
      context,
      title: 'Backup Terenkripsi (AES-256-GCM)',
    );
    if (pass == null || pass.trim().length < 6) return;
    onBusyChanged(true);
    try {
      final encoded = await EncryptedBackupService.encrypt(
        state: ref.read(financeProvider),
        passphrase: pass,
      );
      final saved = await FilePicker.saveFile(
        dialogTitle: 'Simpan Backup Terenkripsi',
        fileName: 'AkarSaku_Backup_$year.akarsaku',
        bytes: Uint8List.fromList(utf8.encode(encoded)),
      );
      if (context.mounted && saved != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backup terenkripsi AES-256-GCM berhasil disimpan.'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuat backup terenkripsi.')),
        );
      }
    } finally {
      onBusyChanged(false);
    }
  }

  Future<void> _restoreEncryptedBackup(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty || !context.mounted) return;
    final pass = await _askPassphrase(
      context,
      title: 'Masukkan Passphrase Backup',
    );
    if (pass == null || pass.isEmpty) return;
    onBusyChanged(true);
    try {
      final bytes = await files.first.readAsBytes();
      final restored = await EncryptedBackupService.decrypt(
        encodedEnvelope: utf8.decode(bytes),
        passphrase: pass,
      );
      await ref.read(financeProvider.notifier).restoreFromBackup(restored);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data berhasil dipulihkan dari backup.'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Passphrase salah atau file backup tidak valid.'),
          ),
        );
      }
    } finally {
      onBusyChanged(false);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    return Column(
      children: [
        BentoCard(
          title: 'Laporan PDF Bulanan',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cetak ringkasan arus kas, rasio kebutuhan/keinginan, kategori terbesar, dan daftar transaksi periode ${month.toString().padLeft(2, '0')}/$year.',
                style: TextStyle(color: t.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: busy ? null : () => _exportPdf(context, ref),
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: const Text('Buat & Simpan Laporan PDF'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.bentoGap),
        BentoCard(
          title: 'Ekspor CSV Transaksi',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ekspor seluruh catatan transaksi ke file CSV untuk Excel atau Google Sheets.',
                style: TextStyle(color: t.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: busy ? null : () => _exportCsv(context, ref),
                  icon: const Icon(Icons.table_chart_rounded, size: 18),
                  label: const Text('Ekspor CSV'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.bentoGap),
        BentoCard(
          title: 'Backup Lokal Terenkripsi (AES-256-GCM)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Seluruh data dienkripsi lokal memakai AES-256-GCM + PBKDF2-HMAC-SHA256 dengan passphrase pilihanmu.',
                style: TextStyle(color: t.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: busy
                          ? null
                          : () => _exportEncryptedBackup(context, ref),
                      icon: const Icon(Icons.lock_rounded, size: 16),
                      label: const Text('Backup'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => _restoreEncryptedBackup(context, ref),
                      icon: const Icon(Icons.restore_rounded, size: 16),
                      label: const Text('Pulihkan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
