import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/theme/app_tokens.dart';
import '../../../shared/providers/finance_providers.dart';
import '../../../shared/widgets/bento_card.dart';
import '../../../shared/widgets/privacy_amount_text.dart';
import '../domain/credit_card_analytics.dart';
import '../../../shared/i18n/app_text.dart';

/// Smart Panel Kartu Kredit (TASK 3.4):
/// - Sisa cap reward bulanan
/// - Jatuh tempo dengan auto-geser libur nasional 2026–2027
/// - Mode Utang Longgar (2 siklus lunas penuh)
/// - Simulasi bunga bayar penuh vs bayar minimum
class CreditCardSmartPanel extends ConsumerStatefulWidget {
  const CreditCardSmartPanel({super.key});

  @override
  ConsumerState<CreditCardSmartPanel> createState() =>
      _CreditCardSmartPanelState();
}

class _CreditCardSmartPanelState extends ConsumerState<CreditCardSmartPanel> {
  String? _selectedCardId;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(financeProvider);
    final cards = s.creditCards;
    if (cards.isEmpty) return const SizedBox.shrink();

    final selected = cards.firstWhere(
      (c) => c.id == _selectedCardId,
      orElse: () => cards.first,
    );
    final today = ref.watch(clockProvider)();
    final summary = CreditCardAnalytics.summarize(selected, today);
    final t = context.tokens;

    final cap = summary.meta.rewardCapMonthly;
    final earned = summary.meta.rewardEarnedThisMonth;
    final remainingCap = summary.meta.remainingRewardCap;
    final capRatio = cap <= 0 ? 0.0 : (earned / cap).clamp(0.0, 1.0);

    final due = summary.dueDate;
    final dueText =
        '${due.effective.day}/${due.effective.month}/${due.effective.year}';

    return BentoCard(
      key: const Key('cc-smart-panel'),
      title: 'Smart Panel Kartu Kredit',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cards.length > 1) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final c in cards)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c.name),
                        selected: c.id == selected.id,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedCardId = c.id);
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          // 1. Pemakaian Limit & Jatuh Tempo Auto-Geser
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tagihan Berjalan',
                      style: TextStyle(color: t.textMuted, fontSize: 12),
                    ),
                    PrivacyAmountText(
                      summary.debtAmount,
                      fit: true,
                      color: summary.debtAmount > 0
                          ? AppTokens.semanticRose
                          : AppTokens.brandEmerald,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (summary.meta.creditLimit > 0)
                      Text(
                        '${summary.utilizationPct}% dari limit',
                        style: TextStyle(color: t.textMuted, fontSize: 11),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Jatuh Tempo',
                      style: TextStyle(color: t.textMuted, fontSize: 12),
                    ),
                    Text(
                      dueText,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (due.isShifted)
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTokens.semanticAmber.withValues(
                            alpha: 0.16,
                          ),
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusPill,
                          ),
                        ),
                        child: Text(
                          '${due.label} ${summary.holidayReason ?? ''}'.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppTokens.semanticAmber,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 2. Sisa Cap Reward Bulanan
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sisa Cap Reward',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: t.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (remainingCap == null)
                const Text(
                  'Tanpa batas',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTokens.brandEmerald,
                  ),
                )
              else
                Flexible(
                  child: PrivacyAmountText(
                    remainingCap,
                    fit: true,
                    textAlign: TextAlign.right,
                    color: remainingCap == 0
                        ? AppTokens.semanticAmber
                        : AppTokens.brandEmerald,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (cap > 0) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusPill),
              child: LinearProgressIndicator(
                value: capRatio,
                minHeight: 7,
                color: capRatio >= 1.0
                    ? AppTokens.semanticAmber
                    : AppTokens.brandEmerald,
                backgroundColor: t.borderSubtle,
              ),
            ),
          ],
          const SizedBox(height: 12),
          // 3. Mode Utang Longgar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: t.borderSubtle,
              borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mode Utang Longgar',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        summary.looseDebtEligible
                            ? '${summary.meta.consecutiveFullPaidCycles} siklus lunas penuh · Layak aktif'
                            : '${summary.meta.consecutiveFullPaidCycles}/${CreditCardAnalytics.looseDebtMinCycles} siklus lunas penuh',
                        style: TextStyle(color: t.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: summary.looseDebtActive,
                  onChanged: (v) {
                    HapticFeedback.lightImpact();
                    ref
                        .read(financeProvider.notifier)
                        .toggleLooseDebtMode(selected.id, v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 4. Simulasi Bunga vs Bayar Minimum
          const Text(
            'Simulasi Bunga Tagihan',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 6),
          if (summary.debtAmount == 0)
            Text(
              'Tidak ada tagihan berjalan. Bunga Rp 0.',
              style: TextStyle(color: t.textMuted, fontSize: 12),
            )
          else ...[
            _SimRow(
              label: 'Bayar Penuh (Disarankan)',
              amount: 0,
              suffix: ' bunga',
              color: AppTokens.brandEmerald,
            ),
            const SizedBox(height: 4),
            _SimRow(
              label:
                  'Bayar Minimum (${summary.simulation.cappedAtMaxMonths ? '120+' : '${summary.simulation.monthsToPayoff}'} bln)',
              amount: summary.simulation.totalMinimumInterest,
              suffix: ' total bunga',
              color: AppTokens.semanticRose,
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Bunga bln 1 (${(summary.meta.monthlyInterestBps / 100).toStringAsFixed(2)}%/bln)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: t.textMuted, fontSize: 11),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: PrivacyAmountText(
                    summary.simulation.firstMonthInterest,
                    fit: true,
                    textAlign: TextAlign.right,
                    style: TextStyle(color: t.textMuted, fontSize: 11),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SimRow extends StatelessWidget {
  const _SimRow({
    required this.label,
    required this.amount,
    required this.suffix,
    required this.color,
  });

  final String label;
  final int amount;
  final String suffix;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12),
        ),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: PrivacyAmountText(
          amount,
          fit: true,
          compact: amount.abs() >= 100000000,
          textAlign: TextAlign.right,
          color: color,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ),
      Text(suffix, style: TextStyle(fontSize: 11, color: color)),
    ],
  );
}
