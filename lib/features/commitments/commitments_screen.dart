import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_helpers.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/models/transaction.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/widgets/privacy_amount_text.dart';
import '../../shared/widgets/screen_scaffold.dart';
import 'domain/installment_simulator.dart';

class CommitmentsScreen extends ConsumerWidget {
  const CommitmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(financeProvider);
    final today = DateHelpers.dateOnly(ref.watch(clockProvider)());
    final t = context.tokens;
    final horizon = DateTime(today.year, today.month + 6, today.day);

    final upcoming = [
      for (final c in s.commitments)
        for (final d in c.occurrencesBetween(today, horizon)) (c, d),
    ]..sort((a, b) => a.$2.compareTo(b.$2));

    return TabScreen(
      title: 'Komitmen',
      children: [
        BentoCard(
          title: 'Tagihan & Cicilan (6 bulan)',
          child: Column(
            children: [
              for (final (c, d) in upcoming.take(8))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    c.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${c.type.label} · ${d.day}/${d.month}/${d.year}',
                    style: TextStyle(color: t.textMuted),
                  ),
                  trailing: PrivacyAmountText(
                    c.amount,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              if (upcoming.length > 8)
                Text(
                  '+${upcoming.length - 8} jadwal lainnya',
                  style: TextStyle(color: t.textMuted, fontSize: 12),
                ),
            ],
          ),
        ),
        const _InstallmentSimulatorCard(),
        BentoCard(
          title: 'Budget Bulan Ini',
          child: Column(
            children: [
              for (final b in s.budgets)
                Builder(
                  builder: (context) {
                    final spent = s.transactions
                        .where(
                          (x) =>
                              x.type == TxType.expense &&
                              x.categoryId == b.categoryId &&
                              x.date.year == today.year &&
                              x.date.month == today.month,
                        )
                        .fold<int>(0, (a, x) => a + x.amount);
                    final ratio = b.limitAmount == 0
                        ? 0.0
                        : spent / b.limitAmount;
                    final color = ratio >= 1
                        ? AppTokens.semanticRose
                        : ratio >= 0.8
                        ? AppTokens.semanticAmber
                        : AppTokens.brandEmerald;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  categoryById(b.categoryId).name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              PrivacyAmountText(
                                spent,
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(' / ', style: TextStyle(color: t.textMuted)),
                              PrivacyAmountText(
                                b.limitAmount,
                                compact: true,
                                style: TextStyle(color: t.textMuted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          _BudgetBar(ratio: ratio, color: color),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
        BentoCard(
          title: 'Tabungan & Goal',
          child: Column(
            children: [
              for (final g in s.goals)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (g.isEmergencyFund)
                            const Icon(
                              Icons.shield_rounded,
                              size: 16,
                              color: AppTokens.brandEmerald,
                            ),
                          if (g.isEmergencyFund) const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              g.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${g.targetAmount == 0 ? 0 : g.currentAmount * 100 ~/ g.targetAmount}%',
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _BudgetBar(
                        ratio: g.targetAmount == 0
                            ? 0
                            : g.currentAmount / g.targetAmount,
                        color: AppTokens.brandEmerald,
                        markers: false,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Progress bar dengan garis penanda 80% & 100%.
class _BudgetBar extends StatelessWidget {
  const _BudgetBar({
    required this.ratio,
    required this.color,
    this.markers = true,
  });
  final double ratio;
  final Color color;
  final bool markers;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    // Skala 0–120% agar overbudget terlihat; tanpa marker skala 0–100%.
    final scale = markers ? 1.2 : 1.0;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        return SizedBox(
          height: 10,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: t.borderSubtle,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Container(
                width: w * (ratio / scale).clamp(0.0, 1.0),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              if (markers) ...[
                Positioned(
                  left: w * 0.8 / scale,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 2, color: AppTokens.semanticAmber),
                ),
                Positioned(
                  left: w * 1.0 / scale - 2,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 2, color: AppTokens.semanticRose),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _InstallmentSimulatorCard extends ConsumerStatefulWidget {
  const _InstallmentSimulatorCard();

  @override
  ConsumerState<_InstallmentSimulatorCard> createState() =>
      _InstallmentSimulatorCardState();
}

class _InstallmentSimulatorCardState
    extends ConsumerState<_InstallmentSimulatorCard> {
  int _price = 6000000;
  int _tenor = 12;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final sim = InstallmentSimulator.simulate(_price, _tenor);
    final allowance = ref.watch(dailyAllowanceProvider).amount;
    final after = allowance - sim.dailyImpact;
    return BentoCard(
      title: 'Simulator Cicilan Baru',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            initialValue: '$_price',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Harga barang (Rp)',
              isDense: true,
            ),
            onChanged: (v) {
              final p = int.tryParse(v.replaceAll(RegExp(r'\D'), ''));
              if (p != null && p > 0) setState(() => _price = p);
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final n in InstallmentSimulator.tenors)
                ChoiceChip(
                  label: Text('$n bln'),
                  selected: n == _tenor,
                  onSelected: (_) => setState(() => _tenor = n),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('Cicilan/bulan', style: TextStyle(color: t.textMuted)),
              const Spacer(),
              PrivacyAmountText(
                sim.monthly,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          Row(
            children: [
              Text('Jatah Harian jadi', style: TextStyle(color: t.textMuted)),
              const Spacer(),
              PrivacyAmountText(
                after < 0 ? 0 : after,
                color: after < allowance * 0.7
                    ? AppTokens.semanticAmber
                    : AppTokens.brandEmerald,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          Row(
            children: [
              Text(
                'Dampak per hari',
                style: TextStyle(color: t.textMuted, fontSize: 12),
              ),
              const Spacer(),
              PrivacyAmountText(
                -sim.dailyImpact,
                style: TextStyle(color: t.textMuted, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
