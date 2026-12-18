import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/constants/holidays.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/date_helpers.dart';
import '../../router/app_router.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/models/commitment.dart';
import '../../shared/models/transaction.dart';
import '../../shared/providers/customization_provider.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/widgets/frosted_hero_card.dart';
import '../../shared/widgets/privacy_amount_text.dart';
import '../../shared/widgets/screen_scaffold.dart';
import '../../shared/widgets/transaction_tile.dart';
import '../../shared/widgets/ui_states.dart';
import '../capture/capture_bottom_sheet.dart';
import '../capture/notification/pending_captures.dart';
import '../wallet/add_account_sheet.dart';
import 'domain/daily_allowance_service.dart';
import 'domain/nudge_service.dart';
import '../../shared/i18n/app_text.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(financeProvider);
    final custom = ref.watch(customizationProvider);
    final loc = custom.locale;
    final layout = custom.homeLayout;
    final allowance = ref.watch(dailyAllowanceProvider);
    final today = ref.watch(clockProvider)();
    final nudge = NudgeService.pick(s, allowance, today);
    final recent = s.recentTransactions.take(6).toList();

    if (!s.isLoaded) {
      return TabScreen(
        title: tr(loc, 'Hari Ini', 'Today'),
        children: const [BentoSkeletonList()],
      );
    }

    return TabScreen(
      title: tr(loc, 'Hari Ini', 'Today'),
      subtitle: '${tr(loc, 'Halo', 'Hello')}, ${s.profile.displayName}',
      children: [
        if (s.accounts.isEmpty || s.transactions.isEmpty)
          _GettingStartedCard(hasAccounts: s.accounts.isNotEmpty),
        _HeroAllowance(
          allowance: allowance,
          hasAccounts: s.accounts.isNotEmpty,
        ),
        if (layout.showBestCard && layout.showNearestBill)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: const [
                Expanded(child: _BestCardTile()),
                SizedBox(width: AppTokens.bentoGap),
                Expanded(child: _NearestBillTile()),
              ],
            ),
          )
        else if (layout.showBestCard)
          const _BestCardTile()
        else if (layout.showNearestBill)
          const _NearestBillTile(),
        if (layout.showSummaryGrid) _SummaryGrid(allowance: allowance),
        if (layout.showNudge && nudge != null) _NudgeCard(nudge: nudge),
        const _PendingCapturesCard(),
        if (layout.showRecentTransactions)
          BentoCard(
            title: 'Transaksi Terbaru',
            trailing: recent.isEmpty
                ? null
                : TextButton(
                    key: const Key('view-all-mutations'),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    onPressed: () => context.push(AppRoutes.mutations),
                    child: const Text('Lihat Semua'),
                  ),
            child: recent.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_rounded,
                    message: 'Belum ada transaksi. Mulai catat dalam 3 detik.',
                    ctaLabel: 'Catat Transaksi Pertama',
                    onCta: () => CaptureBottomSheet.show(context),
                    secondaryCtaLabel: 'Impor e-Statement PDF',
                    onSecondaryCta: () =>
                        CaptureBottomSheet.show(context, initialTab: 1),
                  )
                : Column(
                    children: [
                      for (final tx in recent)
                        TransactionTile(
                          tx: tx,
                          accountName: s.accountById(tx.accountId)?.name,
                          onTap: () => context.push(AppRoutes.mutations),
                        ),
                    ],
                  ),
          ),
      ],
    );
  }
}

/// Panduan awal untuk user baru: rekening → impor PDF.
class _GettingStartedCard extends StatelessWidget {
  const _GettingStartedCard({required this.hasAccounts});
  final bool hasAccounts;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget step({
      required Key key,
      required bool done,
      required String title,
      required String subtitle,
      required String cta,
      required VoidCallback onTap,
    }) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
        color: done ? AppTokens.brandEmerald : t.textMuted,
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: TextStyle(color: t.textMuted)),
      trailing: done
          ? null
          : TextButton(key: key, onPressed: onTap, child: Text(cta)),
    );

    return BentoCard(
      title: 'Mulai pakai AkarSaku',
      accent: AppTokens.brandEmerald,
      child: Column(
        children: [
          step(
            key: const Key('start-import'),
            done: false,
            title: 'Impor e-statement PDF',
            subtitle: hasAccounts
                ? 'Tarik mutasi bulan ini dari bank.'
                : 'Rekening dibuat otomatis dari PDF-mu.',
            cta: 'Impor',
            onTap: () => CaptureBottomSheet.show(context, initialTab: 1),
          ),
          step(
            key: const Key('start-add-account'),
            done: hasAccounts,
            title: 'Tambah rekening / e-wallet',
            subtitle: 'Untuk akun tanpa e-statement (tunai, e-wallet).',
            cta: 'Tambah',
            onTap: () => showAddAccountSheet(context),
          ),
        ],
      ),
    );
  }
}

class _HeroAllowance extends ConsumerWidget {
  const _HeroAllowance({required this.allowance, this.hasAccounts = true});
  final DailyAllowance allowance;
  final bool hasAccounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final cmp = ref.watch(spendingComparisonProvider);
    final a = allowance;
    final accent = !hasAccounts
        ? AppTokens.brandEmerald
        : switch (a.status) {
            AllowanceStatus.safe => AppTokens.brandEmerald,
            AllowanceStatus.caution => AppTokens.semanticAmber,
            AllowanceStatus.deficit => AppTokens.semanticRose,
          };
    final label = !hasAccounts
        ? 'Mulai'
        : switch (a.status) {
            AllowanceStatus.safe => 'Aman',
            AllowanceStatus.caution => 'Waspada',
            AllowanceStatus.deficit => 'Defisit',
          };
    return FrostedHeroCard(
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Jatah Harian',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: t.textMuted, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: PrivacyAmountText(
              a.amount,
              key: const Key('hero-allowance'),
              fit: true,
              animated: true,
              color: a.isDeficit ? AppTokens.semanticRose : null,
              style: Theme.of(context).textTheme.displaySmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 6),
          if (!hasAccounts)
            Text(
              'Tambah rekening di tab Dompet untuk menghitung jatah harianmu.',
              key: const Key('hero-no-accounts'),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: t.textMuted),
            )
          else if (a.isDeficit) ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Defisit / Hentikan Pengeluaran Non-Esensial · ',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppTokens.semanticRose),
                ),
                PrivacyAmountText(
                  -a.deficitAmount,
                  style: Theme.of(context).textTheme.bodySmall,
                  color: AppTokens.semanticRose,
                ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('deficit-review-cta'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTokens.semanticRose,
                side: BorderSide(
                  color: AppTokens.semanticRose.withValues(alpha: 0.45),
                ),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => context.go(AppRoutes.commitments),
              icon: const Icon(Icons.tune_rounded, size: 16),
              label: const Text('Tinjau Tagihan / Jeda Goal'),
            ),
          ] else
            Text(
              '${a.daysUntilPayday} hari s/d gajian · cadangan ${a.reserveBps ~/ 100}% sudah disisihkan',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: t.textMuted),
            ),
          if (hasAccounts && cmp.deltaPct != null) ...[
            const SizedBox(height: 8),
            _ComparisonChip(cmp: cmp),
          ],
        ],
      ),
    );
  }
}

class _ComparisonChip extends StatelessWidget {
  const _ComparisonChip({required this.cmp});
  final SpendingComparison cmp;

  @override
  Widget build(BuildContext context) {
    final pct = cmp.deltaPct!;
    final over = pct > 0;
    final color = over ? AppTokens.semanticAmber : AppTokens.brandEmerald;
    final base = Theme.of(context).textTheme.bodySmall;
    final style = base?.copyWith(color: context.tokens.textMuted);
    return Wrap(
      key: const Key('spending-comparison'),
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        Icon(
          over ? Icons.trending_up_rounded : Icons.trending_down_rounded,
          size: 16,
          color: color,
        ),
        Text(
          '${pct.abs()}% ${over ? 'di atas' : 'di bawah'} rata-rata bulan lalu · ',
          style: style?.copyWith(color: color, fontWeight: FontWeight.w600),
        ),
        PrivacyAmountText(cmp.todayTotal, compact: true, style: style),
        Text('/ ', style: style),
        PrivacyAmountText(cmp.lastMonthDailyAvg, compact: true, style: style),
      ],
    );
  }
}

class _BestCardTile extends ConsumerWidget {
  const _BestCardTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recs = ref.watch(bestCardProvider);
    final cat = ref.watch(activeSpendCategoryProvider);
    final t = context.tokens;
    return BentoCard(
      title: 'Kartu Terbaik',
      trailing: PopupMenuButton<String>(
        tooltip: context.str('Pilih kategori belanja'),
        initialValue: cat,
        onSelected: ref.read(activeSpendCategoryProvider.notifier).set,
        itemBuilder: (_) => [
          for (final c in ['food', 'transport', 'shopping', 'bills', 'other'])
            PopupMenuItem(value: c, child: Text(categoryById(c).name)),
        ],
        child: Icon(categoryIcon(cat), size: 18, color: t.textMuted),
      ),
      child: recs.isEmpty
          ? Text(
              'Belum ada kartu kredit.',
              style: TextStyle(color: t.textMuted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recs.first.account.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  recs.first.capReached
                      ? 'Cap reward penuh'
                      : 'Reward ${(recs.first.rewardBps / 100).toStringAsFixed(recs.first.rewardBps % 100 == 0 ? 0 : 1)}%',
                  style: TextStyle(
                    color: recs.first.capReached
                        ? AppTokens.semanticAmber
                        : AppTokens.brandEmerald,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${recs.first.interestFreeDays} hari bebas bunga',
                  style: TextStyle(color: t.textMuted, fontSize: 12),
                ),
              ],
            ),
    );
  }
}

class _NearestBillTile extends ConsumerWidget {
  const _NearestBillTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(financeProvider);
    final today = DateHelpers.dateOnly(ref.watch(clockProvider)());
    final t = context.tokens;
    final upcoming =
        s.commitments
            .map(
              (c) => (
                c,
                c
                    .occurrencesBetween(
                      today,
                      DateTime(today.year + 1, today.month, today.day),
                    )
                    .firstOrNull,
              ),
            )
            .where((e) => e.$2 != null)
            .toList()
          ..sort((a, b) => a.$2!.compareTo(b.$2!));
    if (upcoming.isEmpty) {
      return BentoCard(
        title: 'Tagihan Terdekat',
        child: Text('Tidak ada tagihan.', style: TextStyle(color: t.textMuted)),
      );
    }
    final (Commitment c, DateTime? due) = upcoming.first;
    final days = DateHelpers.daysBetween(today, due!);
    final soon = days <= 3;
    return BentoCard(
      title: 'Tagihan Terdekat',
      accent: soon ? AppTokens.semanticAmber : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            c.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          PrivacyAmountText(
            c.amount,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          Text(
            days == 0
                ? 'Hari ini'
                : '$days hari lagi${IndonesianHolidays.isNonWorkingDay(due) ? ' · hari libur' : ''}',
            style: TextStyle(
              color: soon ? AppTokens.semanticAmber : t.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 30,
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: () {
                HapticFeedback.mediumImpact();
                ref.read(financeProvider.notifier).markCommitmentPaid(c.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${c.title} ditandai lunas')),
                );
              },
              child: const Text('Lunas', style: TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.allowance});
  final DailyAllowance allowance;

  @override
  Widget build(BuildContext context) {
    final a = allowance;
    Widget cell(String label, int amount, {Color? color}) => BentoCard(
      title: label,
      child: SizedBox(
        width: double.infinity,
        child: PrivacyAmountText(
          amount,
          fit: true,
          color: color,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cell('Saldo Likuid', a.liquidBalance)),
            const SizedBox(width: AppTokens.bentoGap),
            Expanded(
              child: cell(
                'Tagihan CC',
                a.creditCardDue,
                color: a.creditCardDue > 0 ? AppTokens.semanticRose : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.bentoGap),
        Row(
          children: [
            Expanded(child: cell('Kewajiban s/d Gajian', a.commitmentsDue)),
            const SizedBox(width: AppTokens.bentoGap),
            Expanded(
              child: cell(
                'Alokasi Tabungan',
                a.goalAllocation,
                color: AppTokens.brandEmerald,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PendingCapturesCard extends ConsumerWidget {
  const _PendingCapturesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingCapturesProvider);
    if (pending.isEmpty) return const SizedBox.shrink();
    final notifier = ref.read(pendingCapturesProvider.notifier);
    return BentoCard(
      title: 'Notifikasi Bank Terdeteksi',
      accent: AppTokens.brandEmerald,
      child: Column(
        children: [
          for (final p in pending)
            ListTile(
              key: Key('pending-${p.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                p.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: PrivacyAmountText(
                p.type == TxType.income ? p.amount : -p.amount,
                signed: true,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: context.str('Abaikan'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => notifier.dismiss(p.id),
                  ),
                  FilledButton.tonal(
                    onPressed: () async {
                      final ok = await notifier.confirm(p.id);
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Tambah rekening dulu di tab Dompet'),
                          ),
                        );
                      }
                    },
                    child: const Text('Catat'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _NudgeCard extends StatelessWidget {
  const _NudgeCard({required this.nudge});
  final Nudge nudge;

  @override
  Widget build(BuildContext context) {
    final color = switch (nudge.tone) {
      NudgeTone.info => AppTokens.brandEmerald,
      NudgeTone.warning => AppTokens.semanticAmber,
      NudgeTone.danger => AppTokens.semanticRose,
    };
    return BentoCard(
      accent: color,
      child: Row(
        children: [
          Icon(Icons.tips_and_updates_rounded, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(nudge.message)),
        ],
      ),
    );
  }
}
