import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/models/category.dart';
import '../../shared/models/transaction.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/widgets/privacy_amount_text.dart';
import '../../shared/widgets/screen_scaffold.dart';

/// Bedah & Laporan — versi awal (analitik penuh di Fase 5).
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(financeProvider);
    final now = ref.watch(clockProvider)();
    final t = context.tokens;
    final month = s.transactions.where(
      (x) => x.date.year == now.year && x.date.month == now.month,
    );
    final income = month
        .where((x) => x.type == TxType.income)
        .fold<int>(0, (a, x) => a + x.amount);
    final byGroup = <SpendingGroup, int>{};
    final byCat = <String, int>{};
    for (final x in month.where((x) => x.type == TxType.expense)) {
      final g = categoryById(x.categoryId).group;
      byGroup[g] = (byGroup[g] ?? 0) + x.amount;
      byCat[x.categoryId] = (byCat[x.categoryId] ?? 0) + x.amount;
    }
    final expense = byCat.values.fold<int>(0, (a, b) => a + b);
    final cats = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return TabScreen(
      title: 'Bedah',
      children: [
        Row(
          children: [
            Expanded(
              child: BentoCard(
                title: 'Pemasukan',
                child: PrivacyAmountText(
                  income,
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
        BentoCard(
          title: 'Rasio Kebutuhan / Keinginan',
          child: expense == 0
              ? Text(
                  'Belum ada pengeluaran bulan ini.',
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
                      children: [
                        Text(
                          'Kebutuhan ${(byGroup[SpendingGroup.needs] ?? 0) * 100 ~/ expense}%',
                          style: const TextStyle(fontSize: 12),
                        ),
                        Text(
                          'Keinginan ${(byGroup[SpendingGroup.wants] ?? 0) * 100 ~/ expense}%',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        BentoCard(
          title: 'Kategori Terbesar',
          child: Column(
            children: [
              for (final e in cats.take(5))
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
        BentoCard(
          child: Text(
            'Bedah Bocor, Heatmap & Laporan PDF hadir di Fase 5.',
            style: TextStyle(color: t.textMuted),
          ),
        ),
      ],
    );
  }
}
