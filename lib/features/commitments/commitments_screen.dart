import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_helpers.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/models/budget.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/services/notification_service.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/widgets/privacy_amount_text.dart';
import '../../shared/widgets/screen_scaffold.dart';
import 'domain/budget_evaluator.dart';
import 'domain/installment_simulator.dart';
import 'domain/recurring_commitment_service.dart';
import 'domain/savings_impulse_service.dart';
import 'domain/wishlist_and_challenge_provider.dart';
import 'widgets/commitment_sheets.dart';
import '../../shared/i18n/app_text.dart';

class CommitmentsScreen extends ConsumerStatefulWidget {
  const CommitmentsScreen({super.key});

  @override
  ConsumerState<CommitmentsScreen> createState() => _CommitmentsScreenState();
}

class _CommitmentsScreenState extends ConsumerState<CommitmentsScreen> {
  int _tab = 0; // 0 = Tagihan & Cicilan, 1 = Budget, 2 = Tabungan & Rem Belanja

  @override
  Widget build(BuildContext context) {
    return TabScreen(
      title: 'Komitmen',
      children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('Tagihan')),
            ButtonSegment(value: 1, label: Text('Budget')),
            ButtonSegment(value: 2, label: Text('Tabungan')),
          ],
          selected: {_tab},
          onSelectionChanged: (v) {
            HapticFeedback.selectionClick();
            setState(() => _tab = v.first);
          },
        ),
        if (_tab == 0) ...[
          const _BillsTab(),
        ] else if (_tab == 1) ...[
          const _BudgetTab(),
        ] else ...[
          const _SavingsAndImpulseTab(),
        ],
      ],
    );
  }
}

// ───────────────────── Sub-tab 1: Tagihan & Cicilan (4.1) ─────────────────────

class _BillsTab extends ConsumerWidget {
  const _BillsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(financeProvider);
    final today = DateHelpers.dateOnly(ref.watch(clockProvider)());
    final t = context.tokens;
    final horizon = DateTime(today.year, today.month + 6, today.day);

    final dueNow = RecurringCommitmentService.dueCommitments(
      s.commitments,
      today,
    );
    final upcoming = [
      for (final c in s.commitments)
        for (final d in c.occurrencesBetween(today, horizon)) (c, d),
    ]..sort((a, b) => a.$2.compareTo(b.$2));

    return Column(
      children: [
        if (dueNow.isNotEmpty) ...[
          BentoCard(
            title: 'Transaksi Berulang Jatuh Tempo',
            accent: AppTokens.semanticAmber,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${dueNow.length} komitmen sudah jatuh tempo dan siap dicatat otomatis.',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: s.accounts.isEmpty
                        ? null
                        : () async {
                            HapticFeedback.lightImpact();
                            final targetAcc = s.sortedAccounts.first.id;
                            final count = await ref
                                .read(financeProvider.notifier)
                                .processDueRecurringCommitments(
                                  accountId: targetAcc,
                                );
                            if (context.mounted && count > 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '$count transaksi berulang dicatat otomatis.',
                                  ),
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.autorenew_rounded, size: 18),
                    label: const Text('Catat Otomatis Sekarang'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),
        ],
        BentoCard(
          title: 'Tagihan & Cicilan (6 bulan)',
          trailing: TextButton.icon(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            onPressed: () => AddCommitmentSheet.show(context),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Tambah'),
          ),
          child: upcoming.isEmpty
              ? Text(
                  'Belum ada tagihan atau cicilan. Ketuk Tambah untuk mencatat kewajiban rutinmu.',
                  style: TextStyle(color: t.textMuted, fontSize: 13),
                )
              : Column(
                  children: [
                    for (final (c, d) in upcoming.take(8))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          c.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${c.type.label} · ${d.day}/${d.month}/${d.year}',
                          style: TextStyle(color: t.textMuted),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PrivacyAmountText(
                              c.amount,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (!c.isPaidThisCycle &&
                                d.isAtSameMomentAs(
                                  DateHelpers.dateOnly(c.nextDueDate),
                                ))
                              IconButton(
                                tooltip: context.str('Tandai lunas'),
                                icon: const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 20,
                                  color: AppTokens.brandEmerald,
                                ),
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  ref
                                      .read(financeProvider.notifier)
                                      .markCommitmentPaid(c.id);
                                },
                              ),
                          ],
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
        const SizedBox(height: AppTokens.bentoGap),
        const _InstallmentSimulatorCard(),
      ],
    );
  }
}

// ───────────────────────── Sub-tab 2: Budget (4.2) ─────────────────────────

class _BudgetTab extends ConsumerWidget {
  const _BudgetTab();

  static String _periodLabel(BudgetPeriod p) => switch (p) {
    BudgetPeriod.weekly => 'Mingguan',
    BudgetPeriod.monthly => 'Bulanan',
    BudgetPeriod.yearly => 'Tahunan',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(financeProvider);
    final today = DateHelpers.dateOnly(ref.watch(clockProvider)());
    final t = context.tokens;

    return Column(
      children: [
        BentoCard(
          title: 'Budget Kategori',
          trailing: TextButton.icon(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            onPressed: () => AddBudgetSheet.show(context),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Tambah'),
          ),
          child: s.budgets.isEmpty
              ? Text(
                  'Belum ada budget kategori. Buat batas belanja agar dapat peringatan di 80% dan 100%.',
                  style: TextStyle(color: t.textMuted, fontSize: 13),
                )
              : Column(
                  children: [
                    for (final b in s.budgets)
                      Builder(
                        builder: (context) {
                          final eval = BudgetEvaluator.evaluate(
                            budget: b,
                            transactions: s.transactions,
                            today: today,
                          );
                          final color = switch (eval.level) {
                            BudgetAlertLevel.exceeded100 =>
                              AppTokens.semanticRose,
                            BudgetAlertLevel.warning80 =>
                              AppTokens.semanticAmber,
                            BudgetAlertLevel.safe => AppTokens.brandEmerald,
                          };
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${categoryById(b.categoryId).name} · ${_periodLabel(b.period)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: PrivacyAmountText(
                                        eval.spent,
                                        fit: true,
                                        color: color,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      ' / ',
                                      style: TextStyle(color: t.textMuted),
                                    ),
                                    PrivacyAmountText(
                                      b.limitAmount,
                                      compact: true,
                                      style: TextStyle(color: t.textMuted),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                _BudgetBar(ratio: eval.ratio, color: color),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
        ),
        const SizedBox(height: AppTokens.bentoGap),
        BentoCard(
          title: 'Pengingat Lokal (H-1 & Hari-H · 09:00)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jadwalkan notifikasi tagihan otomatis pukul 09:00 (mematuhi Privacy Mode global).',
                style: TextStyle(color: t.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    HapticFeedback.lightImpact();
                    final svc = ref.read(notificationServiceProvider);
                    var scheduled = 0;
                    for (final c in s.commitments) {
                      if (c.isPaidThisCycle) continue;
                      try {
                        await svc.scheduleBillReminders(
                          baseId: c.id.hashCode.abs() % 10000,
                          billTitle: c.title,
                          amount: c.amount,
                          dueDate: c.nextDueDate,
                        );
                        scheduled++;
                      } catch (_) {}
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            scheduled == 0
                                ? 'Belum ada tagihan aktif untuk dijadwalkan.'
                                : '$scheduled pengingat tagihan dijadwalkan (H-1 & Hari-H 09:00).',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(
                    Icons.notifications_active_rounded,
                    size: 18,
                  ),
                  label: const Text('Sinkronkan Jadwal Pengingat'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ────────────────── Sub-tab 3: Tabungan & Rem Belanja (4.3) ──────────────────

class _SavingsAndImpulseTab extends ConsumerStatefulWidget {
  const _SavingsAndImpulseTab();

  @override
  ConsumerState<_SavingsAndImpulseTab> createState() =>
      _SavingsAndImpulseTabState();
}

class _SavingsAndImpulseTabState extends ConsumerState<_SavingsAndImpulseTab> {
  final _checkPriceCtrl = TextEditingController();
  final _checkTitleCtrl = TextEditingController();
  int _waitDays = 3;

  @override
  void dispose() {
    _checkPriceCtrl.dispose();
    _checkTitleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(financeProvider);
    final today = ref.watch(clockProvider)();
    final allowance = ref.watch(dailyAllowanceProvider).amount;
    final impulse = ref.watch(impulseBrakeProvider);
    final t = context.tokens;

    final runway = SavingsImpulseService.computeRunway(
      goals: s.goals,
      transactions: s.transactions,
      commitments: s.commitments,
      today: today,
    );
    final monthlyIncome = SavingsImpulseService.recentMonthlyIncome(
      s.transactions,
      today,
    );
    final pyf = SavingsImpulseService.payYourselfFirstPlan(
      goals: s.goals,
      monthlyIncome: monthlyIncome,
    );

    final checkPrice =
        int.tryParse(_checkPriceCtrl.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    final check = SavingsImpulseService.checkBeforeBuy(
      price: checkPrice,
      dailyAllowance: allowance,
      monthlyIncome: monthlyIncome,
    );

    return Column(
      children: [
        // 1. Runway Dana Darurat
        BentoCard(
          title: 'Runway Dana Darurat',
          accent: runway.runwayMonths < 3 && runway.emergencyBalance > 0
              ? AppTokens.semanticAmber
              : null,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      runway.monthlyEssentialCost == 0
                          ? 'Belum ada data kebutuhan'
                          : '${runway.runwayMonths.toStringAsFixed(1)} bulan bertahan',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          'Dana Darurat: ',
                          style: TextStyle(color: t.textMuted, fontSize: 12),
                        ),
                        Flexible(
                          child: PrivacyAmountText(
                            runway.emergencyBalance,
                            compact: true,
                            color: AppTokens.brandEmerald,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.shield_rounded,
                size: 32,
                color: AppTokens.brandEmerald,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.bentoGap),

        // 2. Goal & Pay Yourself First
        BentoCard(
          title: 'Tabungan & Pay Yourself First',
          trailing: TextButton.icon(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            onPressed: () => AddGoalSheet.show(context),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Tambah'),
          ),
          child: s.goals.isEmpty
              ? Text(
                  'Belum ada target tabungan. Tambah Dana Darurat atau target impianmu.',
                  style: TextStyle(color: t.textMuted, fontSize: 13),
                )
              : Column(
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
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${g.targetAmount == 0 ? 0 : g.currentAmount * 100 ~/ g.targetAmount}%',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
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
                            if (g.payYourselfFirstPct != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Pay Yourself First: ${g.payYourselfFirstPct}% pemasukan',
                                style: TextStyle(
                                  color: t.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    if (pyf.isNotEmpty && monthlyIncome > 0) ...[
                      const Divider(),
                      for (final item in pyf)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Saran setor ${item.goal.title} (${item.pct}%)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            PrivacyAmountText(
                              item.recommendedAmount,
                              compact: true,
                              color: AppTokens.brandEmerald,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 6),
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                              onPressed: item.recommendedAmount <= 0
                                  ? null
                                  : () {
                                      HapticFeedback.lightImpact();
                                      ref
                                          .read(financeProvider.notifier)
                                          .contributeGoal(
                                            goalId: item.goal.id,
                                            amount: item.recommendedAmount,
                                            fromAccountId: s.accounts.isEmpty
                                                ? null
                                                : s.sortedAccounts.first.id,
                                          );
                                    },
                              child: const Text('Setor'),
                            ),
                          ],
                        ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: AppTokens.bentoGap),

        // 3. Cek Sebelum Beli + Wishlist Masa Tunggu
        BentoCard(
          title: 'Cek Sebelum Beli & Wishlist Masa Tunggu',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _checkTitleCtrl,
                decoration: InputDecoration(
                  labelText: context.str('Barang yang ingin dibeli'),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _checkPriceCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: context.str('Harga (Rp)'),
                  prefixText: 'Rp ',
                  isDense: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (checkPrice > 0) ...[
                const SizedBox(height: 10),
                Text(
                  'Setara ${check.allowanceDays} hari Jatah Harian'
                  '${check.workHours > 0 ? ' · ${check.workHours} jam kerja' : ''}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: check.recommendWait
                        ? AppTokens.semanticAmber
                        : AppTokens.brandEmerald,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final d in [1, 3, 7])
                      ChoiceChip(
                        label: Text('Tunggu $d hr'),
                        selected: _waitDays == d,
                        onSelected: (_) => setState(() => _waitDays = d),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonal(
                    onPressed: () {
                      final title = _checkTitleCtrl.text.trim();
                      if (title.isEmpty) return;
                      HapticFeedback.lightImpact();
                      ref
                          .read(impulseBrakeProvider.notifier)
                          .addWishlist(
                            title: title,
                            price: checkPrice,
                            waitDays: _waitDays,
                          );
                      _checkTitleCtrl.clear();
                      _checkPriceCtrl.clear();
                      setState(() {});
                    },
                    child: const Text('Masukkan Wishlist Masa Tunggu'),
                  ),
                ),
              ],
              if (impulse.totalSavedFromCancelled > 0) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.savings_rounded,
                      size: 16,
                      color: AppTokens.brandEmerald,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Berhasil dihemat: ',
                      style: TextStyle(fontSize: 12),
                    ),
                    PrivacyAmountText(
                      impulse.totalSavedFromCancelled,
                      color: AppTokens.brandEmerald,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
              for (final w in impulse.activeWishlist)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    w.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    w.isUnlocked(today)
                        ? 'Masa tunggu selesai'
                        : 'Tunggu ${w.remainingHours(today)} jam lagi',
                    style: TextStyle(color: t.textMuted, fontSize: 11),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PrivacyAmountText(
                        w.price,
                        compact: true,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextButton(
                        onPressed: () => ref
                            .read(impulseBrakeProvider.notifier)
                            .updateWishlistStatus(
                              w.id,
                              WishlistStatus.cancelled,
                            ),
                        child: const Text('Batal'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.bentoGap),

        // 4. Tantangan Hemat 7 Hari
        BentoCard(
          title: 'Tantangan Hemat 7 Hari',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                impulse.challenge.isCompleted
                    ? 'Selamat! Tantangan 7 hari bebas belanja impulsif selesai!'
                    : impulse.challenge.isActive
                    ? 'Progres: ${impulse.challenge.streakCount}/7 hari berhasil menahan belanja impulsif.'
                    : 'Latih disiplin 7 hari tanpa belanja non-esensial.',
                style: TextStyle(color: t.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 10),
              if (!impulse.challenge.isActive)
                FilledButton.tonal(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    ref.read(impulseBrakeProvider.notifier).startChallenge();
                  },
                  child: const Text('Mulai Tantangan 7 Hari'),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var day = 1; day <= 7; day++)
                      FilterChip(
                        label: Text('H$day'),
                        selected: impulse.challenge.completedDays.contains(day),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          ref
                              .read(impulseBrakeProvider.notifier)
                              .toggleChallengeDay(day);
                        },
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
  late final TextEditingController _priceCtrl;

  @override
  void initState() {
    super.initState();
    _priceCtrl = TextEditingController(
      text: _ThousandSeparatorFormatter.formatDigits('$_price'),
    );
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    super.dispose();
  }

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
          Text(
            'Harga barang',
            style: TextStyle(
              color: t.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _priceCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              const _ThousandSeparatorFormatter(),
            ],
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              hintText: context.str('600,000'),
              prefixText: 'Rp ',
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
              Expanded(
                child: Text(
                  'Cicilan/bulan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: t.textMuted),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: PrivacyAmountText(
                  sim.monthly,
                  fit: true,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Jatah Harian jadi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: t.textMuted),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: PrivacyAmountText(
                  after < 0 ? 0 : after,
                  fit: true,
                  textAlign: TextAlign.right,
                  color: after < allowance * 0.7
                      ? AppTokens.semanticAmber
                      : AppTokens.brandEmerald,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Dampak per hari',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: t.textMuted, fontSize: 12),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: PrivacyAmountText(
                  -sim.dailyImpact,
                  fit: true,
                  textAlign: TextAlign.right,
                  style: TextStyle(color: t.textMuted, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Formatter pemisah ribuan angka saat mengetik (mis. `600000` → `600,000`).
class _ThousandSeparatorFormatter extends TextInputFormatter {
  const _ThousandSeparatorFormatter();

  static String formatDigits(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return buf.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = formatDigits(newValue.text);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
