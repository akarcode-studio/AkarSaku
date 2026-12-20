import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/bento_card.dart';
import '../../core/widgets/formatters.dart';
import '../../shared/i18n/app_text.dart';
import '../../shared/models/category.dart';
import '../home/transaction_detail_sheet.dart';
import '../../core/theme/akar_icons.dart';

class InsightsScreen extends StatefulWidget {
  final AkarSakuUiState state;

  const InsightsScreen({super.key, required this.state});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  // 0: Bulan Ini, 1: Bulan Lalu, 2: Semua Waktu
  int _period = 2;
  bool _periodInitialized = false;
  bool _autoCategorizing = false;

  static const List<Color> _catPalette = [
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
    Color(0xFF06B6D4),
    Color(0xFFEF4444),
    Color(0xFF84CC16),
  ];

  List<TransactionModel> _filterByPeriod(List<TransactionModel> all) {
    final now = DateTime.now();
    if (!_periodInitialized && all.isNotEmpty) {
      _periodInitialized = true;
      final hasThisMonth = all.any(
        (t) => t.date.year == now.year && t.date.month == now.month,
      );
      _period = hasThisMonth ? 0 : 2;
    }
    if (_period == 2) return all;
    final target = _period == 0
        ? DateTime(now.year, now.month)
        : DateTime(now.year, now.month - 1);
    return all
        .where(
          (t) => t.date.year == target.year && t.date.month == target.month,
        )
        .toList();
  }

  Future<void> _runAutoCategorize() async {
    if (_autoCategorizing) return;
    setState(() => _autoCategorizing = true);
    HapticFeedback.mediumImpact();
    final count = await widget.state.onAutoCategorizeAll?.call() ?? 0;
    if (!mounted) return;
    setState(() => _autoCategorizing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          count > 0
              ? '$count transaksi berhasil dikategorikan otomatis!'
              : 'Semua transaksi sudah memiliki kategori terbaik.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openCategoryTransactions(
    BuildContext context,
    _CategoryBucket bucket,
    AkarPalette p,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(ctx).size.height * 0.72,
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: p.border),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: bucket.color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(bucket.icon, color: bucket.color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bucket.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: p.textPrimary,
                          ),
                        ),
                        Text(
                          '${bucket.items.length} transaksi · Ketuk untuk ubah kategori',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    AkarFormat.rupiah(
                      bucket.total,
                      masked: widget.state.privacyMode,
                    ),
                    style: AkarFormat.tabularStyle.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: p.border, height: 1),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                itemCount: bucket.items.length,
                separatorBuilder: (_, _) => Divider(color: p.border, height: 1),
                itemBuilder: (_, i) {
                  final tx = bucket.items[i];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: () {
                      Navigator.pop(ctx);
                      TransactionDetailSheet.show(
                        context,
                        state: widget.state,
                        tx: tx,
                      );
                    },
                    title: Text(
                      tx.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      '${tx.accountName} · ${tx.dateLabel}',
                      style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                    ),
                    trailing: Text(
                      AkarFormat.rupiah(
                        tx.amount,
                        masked: widget.state.privacyMode,
                      ),
                      style: AkarFormat.tabularStyle.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: tx.amount < 0
                            ? p.textPrimary
                            : AkarSemanticColors.safe,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final p = state.palette;
    final masked = state.privacyMode;

    final txs = _filterByPeriod(state.allTransactions);
    final expenses = txs
        .where((t) => t.amount < 0 && !t.isTransferPair)
        .toList();
    final incomes = txs
        .where((t) => t.amount > 0 && !t.isTransferPair)
        .toList();

    final totalExpense = expenses.fold<int>(0, (s, t) => s + t.amount.abs());
    final totalIncome = incomes.fold<int>(0, (s, t) => s + t.amount);
    final netFlow = totalIncome - totalExpense;

    // Hitung jumlah hari unik / periode untuk rata-rata harian
    final uniqueDays = expenses
        .map((t) => '${t.date.year}-${t.date.month}-${t.date.day}')
        .toSet()
        .length;
    final avgPerDay = uniqueDays > 0 ? (totalExpense / uniqueDays).round() : 0;

    // Hitung Rasio 50 / 30 / 20 nyata
    var needsTotal = 0;
    var wantsTotal = 0;
    var savingsTotal = 0;
    for (final t in expenses) {
      final v = t.amount.abs();
      switch (t.spendingGroup) {
        case SpendingGroup.needs:
          needsTotal += v;
        case SpendingGroup.wants:
          wantsTotal += v;
        case SpendingGroup.savings:
          savingsTotal += v;
        default:
          needsTotal += v;
      }
    }
    final ratioDenom = needsTotal + wantsTotal + savingsTotal;
    final needsPct = ratioDenom > 0
        ? ((needsTotal * 100) / ratioDenom).round()
        : 0;
    final wantsPct = ratioDenom > 0
        ? ((wantsTotal * 100) / ratioDenom).round()
        : 0;
    final savingsPct = ratioDenom > 0
        ? (100 - needsPct - wantsPct).clamp(0, 100)
        : 0;

    // Agregasi per kategori pengeluaran
    final expMap = <String, List<TransactionModel>>{};
    for (final t in expenses) {
      expMap.putIfAbsent(t.categoryId, () => []).add(t);
    }
    final expBuckets = expMap.entries.map((e) {
      final total = e.value.fold<int>(0, (s, t) => s + t.amount.abs());
      final first = e.value.first;
      return _CategoryBucket(
        categoryId: e.key,
        name: first.category,
        icon: first.icon,
        total: total,
        items: e.value..sort((a, b) => a.amount.compareTo(b.amount)),
        color:
            _catPalette[expMap.keys.toList().indexOf(e.key) %
                _catPalette.length],
      );
    }).toList()..sort((a, b) => b.total.compareTo(a.total));

    // Reassign palette colors in sorted rank order
    for (var i = 0; i < expBuckets.length; i++) {
      expBuckets[i] = expBuckets[i].withColor(
        _catPalette[i % _catPalette.length],
      );
    }

    // Agregasi per kategori pemasukan
    final incMap = <String, List<TransactionModel>>{};
    for (final t in incomes) {
      incMap.putIfAbsent(t.categoryId, () => []).add(t);
    }
    final incBuckets = incMap.entries.map((e) {
      final total = e.value.fold<int>(0, (s, t) => s + t.amount);
      final first = e.value.first;
      return _CategoryBucket(
        categoryId: e.key,
        name: first.category,
        icon: first.icon,
        total: total,
        items: e.value..sort((a, b) => b.amount.compareTo(a.amount)),
        color: AkarSemanticColors.safe,
      );
    }).toList()..sort((a, b) => b.total.compareTo(a.total));

    // Top 5 pengeluaran terbesar
    final topSpends = [...expenses]
      ..sort((a, b) => b.amount.abs().compareTo(a.amount.abs()));

    // Transaksi belum terkategori (`other` / `other_in`)
    final uncategorizedCount = state.allTransactions
        .where((t) => t.categoryId == 'other' || t.categoryId == 'other_in')
        .length;

    // Latte factor nyata: kategori Wants terbesar
    final wantsBuckets = expBuckets
        .where((b) => b.items.first.spendingGroup == SpendingGroup.wants)
        .toList();
    final latteBucket = wantsBuckets.isNotEmpty
        ? wantsBuckets.first
        : (expBuckets.isNotEmpty ? expBuckets.first : null);
    final annualLatte = (latteBucket?.total ?? 0) * 12;
    final savedPerYear = (annualLatte * (state.cuttingPercent / 100)).round();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.of(context).padding.top + 14,
        16,
        116,
      ),
      children: [
        // Header + Period Filter
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Bedah Pengeluaran',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: p.textPrimary,
              ),
            ),
            if (uncategorizedCount > 0)
              GestureDetector(
                onTap: _runAutoCategorize,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 14,
                        color: p.accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _autoCategorizing ? '...' : 'Auto-Kategori',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: p.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Period Selector (Bulan Ini / Bulan Lalu / Semua)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: ['Bulan Ini', 'Bulan Lalu', 'Semua'].asMap().entries.map((
              e,
            ) {
              final active = _period == e.key;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _period = e.key);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? p.accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      e.value,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active ? p.onAccent : p.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        // Ringkasan Arus Kas (Cashflow Bento)
        BentoCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'RINGKASAN ARUS KAS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pemasukan',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AkarFormat.rupiah(totalIncome, masked: masked),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AkarFormat.tabularStyle.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AkarSemanticColors.safe,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengeluaran',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AkarFormat.rupiah(totalExpense, masked: masked),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AkarFormat.tabularStyle.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AkarSemanticColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(color: p.border, height: 1),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Selisih Bersih',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                  Text(
                    '${netFlow >= 0 ? '+' : ''}${AkarFormat.rupiah(netFlow, masked: masked)}',
                    style: AkarFormat.tabularStyle.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: netFlow >= 0
                          ? AkarSemanticColors.safe
                          : AkarSemanticColors.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Rata-rata Pengeluaran / Hari Aktif',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                  Text(
                    AkarFormat.rupiah(avgPerDay, masked: masked),
                    style: AkarFormat.tabularStyle.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Rasio 50 / 30 / 20 Asli
        BentoCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'RASIO PENGELUARAN (KEBUTUHAN · KEINGINAN · TABUNGAN)',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ratioDenom == 0
                    ? Container(height: 12, color: p.cardElevated)
                    : Row(
                        children: [
                          if (needsPct > 0)
                            Expanded(
                              flex: needsPct,
                              child: Container(
                                height: 12,
                                color: AkarSemanticColors.safe,
                              ),
                            ),
                          if (wantsPct > 0)
                            Expanded(
                              flex: wantsPct,
                              child: Container(
                                height: 12,
                                color: AkarSemanticColors.warning,
                              ),
                            ),
                          if (savingsPct > 0)
                            Expanded(
                              flex: savingsPct,
                              child: Container(height: 12, color: p.accent),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Kebutuhan $needsPct%',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: p.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Keinginan $wantsPct%',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AkarSemanticColors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Tabungan $savingsPct%',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: p.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // BEDAH PENGELUARAN PER KATEGORI (DONUT CHART + RANKING LENGKAP)
        BentoCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'PENGELUARAN PER KATEGORI',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: p.textSecondary,
                    ),
                  ),
                  Text(
                    'Ketuk kategori untuk detail',
                    style: TextStyle(fontSize: 10.5, color: p.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (expBuckets.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'Belum ada pengeluaran di periode ini.',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                  ),
                )
              else ...[
                // Donut Chart (GPU-composited CustomPainter, ringan 120fps)
                SizedBox(
                  height: 170,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 156,
                        height: 156,
                        child: CustomPaint(
                          painter: _DonutChartPainter(
                            buckets: expBuckets.take(6).toList(),
                            total: totalExpense,
                            trackColor: p.cardElevated,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${expenses.length} tx',
                            style: TextStyle(
                              fontSize: 11,
                              color: p.textSecondary,
                            ),
                          ),
                          Text(
                            AkarFormat.rupiah(totalExpense, masked: masked),
                            style: AkarFormat.tabularStyle.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Daftar Peringkat Lengkap Per Kategori
                ...expBuckets.map((b) {
                  final pct = totalExpense > 0 ? b.total / totalExpense : 0.0;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _openCategoryTransactions(context, b, p),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: b.color.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(b.icon, color: b.color, size: 17),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      b.name,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${b.items.length} transaksi · ${(pct * 100).toStringAsFixed(1)}%',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                AkarFormat.rupiah(b.total, masked: masked),
                                style: AkarFormat.tabularStyle.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                AkarIcons.chevronRight,
                                size: 16,
                                color: p.textMuted,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct.clamp(0.0, 1.0),
                              minHeight: 5,
                              backgroundColor: p.cardElevated,
                              valueColor: AlwaysStoppedAnimation(b.color),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // TOP 5 PENGELUARAN TERBESAR
        if (topSpends.isNotEmpty) ...[
          BentoCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOP 5 PENGELUARAN TERBESAR',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                ...topSpends.take(5).map((tx) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => TransactionDetailSheet.show(
                      context,
                      state: state,
                      tx: tx,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Icon(tx.icon, size: 18, color: p.accent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${tx.category} · ${tx.accountName} · ${tx.dateLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            AkarFormat.rupiah(tx.amount.abs(), masked: masked),
                            style: AkarFormat.tabularStyle.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AkarSemanticColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Bedah Kebocoran Nyata + Slider Pemangkasan
        if (latteBucket != null) ...[
          BentoCard(
            palette: p,
            borderColor: AkarSemanticColors.danger.withValues(alpha: 0.30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      color: AkarSemanticColors.danger,
                      size: 18,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'POS PENGELUARAN DOMINAN',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: AkarSemanticColors.danger,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${latteBucket.name} (${latteBucket.items.length}x)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Total ${AkarFormat.rupiah(latteBucket.total, masked: masked)} · proyeksi ${AkarFormat.rupiah(annualLatte, masked: masked)}/tahun.',
                  style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Skenario Pangkas:',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    Text(
                      '${state.cuttingPercent}% (+${AkarFormat.rupiah(savedPerYear, masked: masked)}/thn)',
                      style: AkarFormat.tabularStyle.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AkarSemanticColors.safe,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: state.cuttingPercent.toDouble(),
                  min: 10,
                  max: 70,
                  divisions: 6,
                  activeColor: AkarSemanticColors.safe,
                  onChanged: (v) => state.updateCuttingPercent(v.round()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // SUMBER PEMASUKAN PER KATEGORI
        if (incBuckets.isNotEmpty)
          BentoCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SUMBER PEMASUKAN PER KATEGORI',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                ...incBuckets.map((b) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _openCategoryTransactions(context, b, p),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            b.icon,
                            size: 18,
                            color: AkarSemanticColors.safe,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${b.name} (${b.items.length}x)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '+${AkarFormat.rupiah(b.total, masked: masked)}',
                            style: AkarFormat.tabularStyle.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AkarSemanticColors.safe,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
      ],
    );
  }
}

class _CategoryBucket {
  final String categoryId;
  final String name;
  final IconData icon;
  final int total;
  final List<TransactionModel> items;
  final Color color;

  const _CategoryBucket({
    required this.categoryId,
    required this.name,
    required this.icon,
    required this.total,
    required this.items,
    required this.color,
  });

  _CategoryBucket withColor(Color c) => _CategoryBucket(
    categoryId: categoryId,
    name: name,
    icon: icon,
    total: total,
    items: items,
    color: c,
  );
}

class _DonutChartPainter extends CustomPainter {
  final List<_CategoryBucket> buckets;
  final int total;
  final Color trackColor;

  const _DonutChartPainter({
    required this.buckets,
    required this.total,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 12;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const strokeWidth = 22.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (total <= 0 || buckets.isEmpty) return;

    var startAngle = -math.pi / 2;
    const gap = 0.04;
    for (final b in buckets) {
      final sweep = (b.total / total) * (2 * math.pi);
      if (sweep <= 0) continue;
      final paint = Paint()
        ..color = b.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        rect,
        startAngle,
        (sweep - gap).clamp(0.02, 2 * math.pi),
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) =>
      oldDelegate.total != total ||
      oldDelegate.buckets.length != buckets.length;
}
