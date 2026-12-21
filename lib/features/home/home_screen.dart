import 'dart:io';

import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/i18n/app_text.dart';

import 'package:flutter/services.dart';

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/bento_card.dart';
import '../../core/widgets/frosted_surface.dart';
import '../../core/widgets/formatters.dart';
import 'transaction_detail_sheet.dart';
import '../../core/theme/akar_icons.dart';

class HomeScreen extends StatelessWidget {
  final AkarSakuUiState state;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenSearch;
  final VoidCallback onGoToWallet;
  final VoidCallback onOpenOnboarding;
  final void Function(int tab)? onOpenCapture;

  const HomeScreen({
    super.key,
    required this.state,
    required this.onOpenProfile,
    required this.onOpenSearch,
    required this.onGoToWallet,
    required this.onOpenOnboarding,
    this.onOpenCapture,
  });

  @override
  Widget build(BuildContext context) {
    final p = state.palette;
    final gap = p.density.sectionGap;
    final isEn = state.language == 'EN';
    final nextBill = state.bills.isEmpty
        ? BillModel(
            id: '',
            title: isEn ? 'No bills yet' : 'Belum ada tagihan',
            dueLabel: isEn ? 'CLEAR' : 'AMAN',
            amount: 0,
            isPaid: true,
          )
        : state.bills.first;

    return Column(
      children: [
        // Sticky Top Header: Greeting + Sync Pill + Search + Eye Privacy + Avatar
        Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.of(context).padding.top + 12,
            16,
            10,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: state.isSynced
                                ? AkarSemanticColors.safe
                                : AkarSemanticColors.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          state.isSynced ? 'Online · Cloud' : 'Offline',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: state.isSynced
                                ? p.textSecondary
                                : AkarSemanticColors.danger,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isEn
                          ? 'Hi, ${state.userName}'
                          : 'Halo, ${state.userName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              _HeaderIconBtn(
                icon: AkarIcons.search,
                palette: p,
                onTap: onOpenSearch,
              ),
              const SizedBox(width: 8),
              _HeaderIconBtn(
                icon: state.privacyMode ? AkarIcons.eyeOff : AkarIcons.eye,
                palette: p,
                active: state.privacyMode,
                onTap: () {
                  HapticFeedback.selectionClick();
                  state.togglePrivacy();
                },
              ),
              const SizedBox(width: 8),
              // Avatar with Emerald Ring & Settings Badge
              GestureDetector(
                onTap: onOpenProfile,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF10B981), Color(0xFF0B3C2D)],
                        ),
                        border: Border.all(color: p.accent, width: 2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      alignment: Alignment.center,
                      child:
                          state.avatarPath != null &&
                              File(state.avatarPath!).existsSync()
                          ? Image.file(
                              File(state.avatarPath!),
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                            )
                          : Text(
                              state.userName.isNotEmpty
                                  ? state.userName[0].toUpperCase()
                                  : 'A',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: p.card,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.border),
                        ),
                        child: Icon(
                          AkarIcons.settings,
                          size: 10,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: RefreshIndicator(
            color: p.accent,
            onRefresh: () async {
              HapticFeedback.lightImpact();
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: ListView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
              children: [
                // HERO FROSTED CARD — Jatah Harian (Safe-to-Spend) + Mode Defisit
                _HeroSafeToSpendCard(
                  state: state,
                  palette: p,
                  isEn: isEn,
                  onOpenCapture: onOpenCapture,
                ),

                SizedBox(height: gap),

                // Budget banners (over-budget merah, tagihan H≤7 kuning)
                ..._buildBudgetBanners(context, state, p, isEn),

                // 2-Column Bento: Kartu Terbaik & Tagihan Terdekat
                Row(
                  children: [
                    Expanded(
                      child: BentoCard(
                        palette: p,
                        onTap: onGoToWallet,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  AkarIcons.bankCard,
                                  size: 15,
                                  color: p.accent,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isEn ? 'BEST CARD' : 'KARTU TERBAIK',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              state.wallets.any((w) => w.isCreditCard)
                                  ? state.wallets
                                        .firstWhere((w) => w.isCreditCard)
                                        .name
                                  : 'Belum ada CC',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              state.wallets.any((w) => w.isCreditCard)
                                  ? 'Ketuk untuk detail di Dompet'
                                  : 'Tambah di Dompet',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: state.wallets.any((w) => w.isCreditCard)
                                    ? AkarSemanticColors.safe
                                    : p.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: BentoCard(
                        palette: p,
                        onTap: () {
                          if (nextBill.id.isEmpty) return;
                          HapticFeedback.lightImpact();
                          state.markBillPaid(nextBill.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                nextBill.isPaid
                                    ? '${nextBill.title} ditandai lunas'
                                    : '${nextBill.title} dikembalikan ke belum lunas',
                              ),
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_rounded,
                                  size: 14,
                                  color: nextBill.isPaid
                                      ? AkarSemanticColors.safe
                                      : AkarSemanticColors.warning,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  nextBill.isPaid
                                      ? 'LUNAS'
                                      : nextBill.dueLabel.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                    color: nextBill.isPaid
                                        ? AkarSemanticColors.safe
                                        : AkarSemanticColors.warning,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              nextBill.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                decoration:
                                    nextBill.isPaid && nextBill.id.isNotEmpty
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              AkarFormat.rupiah(
                                nextBill.amount,
                                masked: state.privacyMode,
                              ),
                              style: AkarFormat.tabularStyle.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: gap),

                // Compact Bento Metric Strip (Format kompak aman 360px)
                BentoCard(
                  palette: p,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _MiniMetric(
                        label: isEn ? 'Balance' : 'Saldo',
                        value: AkarFormat.compactRupiah(
                          state.totalBalance,
                          masked: state.privacyMode,
                          isEnglish: isEn,
                        ),
                        palette: p,
                      ),
                      _MiniMetric(
                        label: isEn ? 'Cashflow' : 'Arus Kas',
                        value: AkarFormat.compactRupiah(
                          state.monthlyCashflow,
                          masked: state.privacyMode,
                          showSign: state.monthlyCashflow != 0,
                          isEnglish: isEn,
                        ),
                        valueColor: state.monthlyCashflow >= 0
                            ? AkarSemanticColors.safe
                            : AkarSemanticColors.danger,
                        palette: p,
                      ),
                      _MiniMetric(
                        label: 'Budget',
                        value: '${state.budgetUsedPct}%',
                        palette: p,
                      ),
                      _MiniMetric(
                        label: isEn ? 'CC Debt' : 'Utang CC',
                        value: AkarFormat.compactRupiah(
                          state.ccDebt,
                          masked: state.privacyMode,
                          isEnglish: isEn,
                        ),
                        valueColor: AkarSemanticColors.warning,
                        palette: p,
                      ),
                    ],
                  ),
                ),

                // Conditional Dismissible Nudge (hanya tampil jika benar-benar ada akun belum dicocokkan)
                if (state.showNudge && state.unreconciledCount > 0) ...[
                  SizedBox(height: gap),
                  Dismissible(
                    key: const ValueKey('home_nudge'),
                    direction: DismissDirection.horizontal,
                    onDismissed: (_) => state.dismissNudge(),
                    child: BentoCard(
                      palette: p,
                      borderColor: AkarSemanticColors.warning.withValues(
                        alpha: 0.35,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AkarSemanticColors.warning.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.lightbulb_outline_rounded,
                              color: AkarSemanticColors.warning,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${state.unreconciledCount} akun belum dicocokkan',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Geser untuk tutup · atau ketuk Dompet',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: onOpenOnboarding,
                            icon: Icon(
                              Icons.tune_rounded,
                              size: 18,
                              color: p.textSecondary,
                            ),
                            tooltip: context.str('Atur Gajian'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                SizedBox(height: gap + 4),

                // Recent Transactions Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEn ? 'Recent Activity' : 'Mutasi Terbaru',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: onOpenSearch,
                      child: Text(
                        isEn ? 'Search & Filter >' : 'Cari & Filter >',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Transaction List — tampilkan Top 10 terbaru saja
                ...List.generate(
                  state.transactions.length > 10
                      ? 10
                      : state.transactions.length,
                  (index) {
                    final tx = state.transactions[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: BentoCard(
                        palette: p,
                        radius: 18,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        onTap: () => TransactionDetailSheet.show(
                          context,
                          state: state,
                          tx: tx,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: p.cardElevated,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(tx.icon, size: 19, color: p.accent),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          tx.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (tx.verified) ...[
                                        const SizedBox(width: 5),
                                        const Icon(
                                          AkarIcons.verified,
                                          size: 13,
                                          color: AkarSemanticColors.safe,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${context.str(tx.category)} · ${tx.accountName} · ${context.str(tx.dateLabel)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              AkarFormat.rupiah(
                                tx.amount,
                                masked: state.privacyMode,
                                showSign: !tx.isTransferPair,
                              ),
                              style: AkarFormat.tabularStyle.copyWith(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: tx.isTransferPair
                                    ? p.textSecondary
                                    : (tx.amount < 0
                                          ? p.textPrimary
                                          : AkarSemanticColors.safe),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                if (state.allTransactions.length > 10)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: BentoCard(
                      palette: p,
                      onTap: onOpenSearch,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Lihat Semua Mutasi (${state.allTransactions.length})',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: p.accent,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildBudgetBanners(
    BuildContext context,
    AkarSakuUiState state,
    AkarPalette p,
    bool isEn,
  ) {
    final banners = <Widget>[];
    // Over-budget banner (merah)
    final overBudget = state.budgets
        .where((b) => b.usedPercent >= 100)
        .toList();
    if (overBudget.isNotEmpty) {
      banners.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AkarSemanticColors.danger.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AkarSemanticColors.danger.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  AkarIcons.budget,
                  size: 16,
                  color: AkarSemanticColors.danger,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${overBudget.length} budget telah melewati batas bulan ini',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AkarSemanticColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    // Tagihan mendesak H≤7 (kuning)
    final urgentBills = state.bills.where((b) {
      if (b.isPaid) return false;
      final due = b.daysUntil;
      return due != null && due <= 7;
    }).toList();
    if (urgentBills.isNotEmpty) {
      banners.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () {
              if (urgentBills.isNotEmpty) {
                state.onEditBill?.call(context, urgentBills.first.id);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.40),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${urgentBills.length} tagihan jatuh tempo dalam 7 hari — tap untuk lihat',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFF59E0B),
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: Color(0xFFF59E0B),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return banners;
  }
}

class _HeroSafeToSpendCard extends StatelessWidget {
  final AkarSakuUiState state;
  final AkarPalette palette;
  final bool isEn;
  final void Function(int tab)? onOpenCapture;

  const _HeroSafeToSpendCard({
    required this.state,
    required this.palette,
    required this.isEn,
    this.onOpenCapture,
  });

  @override
  Widget build(BuildContext context) {
    final isDeficit =
        state.wallets.isNotEmpty &&
        (state.deficitMode || state.dailyAllowance <= 0);
    final statusColor = isDeficit
        ? AkarSemanticColors.danger
        : AkarSemanticColors.safe;
    final cap = state.dailyAllowanceCap;
    final progress = (cap > 0) ? (state.spentToday / cap).clamp(0.0, 1.0) : 0.0;

    return FrostedSurface(
      borderRadius: BorderRadius.circular(26),
      blurSigma: 20,
      tintColor: isDeficit
          ? AkarSemanticColors.danger.withValues(
              alpha: palette.isDark ? 0.16 : 0.10,
            )
          : (palette.isDark
                ? const Color(0xFF0B3C2D).withValues(alpha: 0.62)
                : Colors.white.withValues(alpha: 0.80)),
      borderColor: isDeficit
          ? AkarSemanticColors.danger.withValues(alpha: 0.40)
          : palette.accent.withValues(alpha: palette.isDark ? 0.28 : 0.22),
      padding: EdgeInsets.all(palette.density.cardPadding + 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Month selector
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  state.goToPreviousMonth();
                },
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: 20,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                () {
                  const monthsId = [
                    '',
                    'Jan',
                    'Feb',
                    'Mar',
                    'Apr',
                    'Mei',
                    'Jun',
                    'Jul',
                    'Ags',
                    'Sep',
                    'Okt',
                    'Nov',
                    'Des',
                  ];
                  const monthsEn = [
                    '',
                    'Jan',
                    'Feb',
                    'Mar',
                    'Apr',
                    'May',
                    'Jun',
                    'Jul',
                    'Aug',
                    'Sep',
                    'Oct',
                    'Nov',
                    'Dec',
                  ];
                  final months = isEn ? monthsEn : monthsId;
                  return '${months[state.selectedMonth.month]} '
                      '${state.selectedMonth.year}';
                }(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: state.canGoNextMonth
                    ? () {
                        HapticFeedback.lightImpact();
                        state.goToNextMonth();
                      }
                    : null,
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: state.canGoNextMonth
                      ? palette.textSecondary
                      : palette.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isEn ? 'DAILY SAFE-TO-SPEND' : 'JATAH HARIAN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: palette.textSecondary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  isDeficit
                      ? 'Mode Defisit'
                      : 'Aman · ${state.daysToPayday}h lagi',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Animated Counter
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: state.dailyAllowance.toDouble()),
            duration: const Duration(milliseconds: 420),
            curve: const Cubic(0.32, 0.72, 0, 1),
            builder: (context, val, _) {
              return FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  AkarFormat.rupiah(val.round(), masked: state.privacyMode),
                  style: AkarFormat.tabularStyle.copyWith(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.0,
                    color: isDeficit
                        ? AkarSemanticColors.danger
                        : palette.textPrimary,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: isDeficit ? 1.0 : progress,
              minHeight: 7,
              backgroundColor: palette.isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.black.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation<Color>(
                isDeficit ? AkarSemanticColors.danger : palette.accent,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isDeficit
                      ? 'Defisit ${AkarFormat.rupiah((state.ccDebt + state.upcomingBills + state.goalReserved - state.totalBalance).clamp(0, 999999999), masked: state.privacyMode)} menuju gajian — tinjau tagihan'
                      : 'Terpakai ${AkarFormat.rupiah(state.spentToday, masked: state.privacyMode)} hari ini',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDeficit
                        ? AkarSemanticColors.danger
                        : palette.textSecondary,
                  ),
                ),
              ),
              Text(
                'Cadangan ${(state.reserveRate * 100).round()}%',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 3 Tombol Cepat
          Row(
            children: [
              _QuickBtn(
                label: isEn ? 'Expense' : 'Keluar',
                icon: AkarIcons.arrowExpense,
                palette: palette,
                onTap: () => onOpenCapture?.call(0),
              ),
              const SizedBox(width: 8),
              _QuickBtn(
                label: isEn ? 'Income' : 'Masuk',
                icon: AkarIcons.income,
                palette: palette,
                onTap: () => onOpenCapture?.call(0),
              ),
              const SizedBox(width: 8),
              _QuickBtn(
                label: 'Impor PDF',
                icon: AkarIcons.pdf,
                palette: palette,
                onTap: () => onOpenCapture?.call(1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final AkarPalette palette;
  final VoidCallback? onTap;

  const _QuickBtn({
    required this.label,
    required this.icon,
    required this.palette,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap?.call();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: palette.cardElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: palette.accent),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconBtn extends StatelessWidget {
  final IconData icon;
  final AkarPalette palette;
  final VoidCallback onTap;
  final bool active;

  const _HeaderIconBtn({
    required this.icon,
    required this.palette,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: active ? palette.accent.withValues(alpha: 0.16) : palette.card,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: active
                ? palette.accent.withValues(alpha: 0.4)
                : palette.border,
          ),
        ),
        child: Icon(
          icon,
          size: 19,
          color: active ? palette.accent : palette.textPrimary,
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final AkarPalette palette;

  const _MiniMetric({
    required this.label,
    required this.value,
    this.valueColor,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: palette.textSecondary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: AkarFormat.tabularStyle.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: valueColor ?? palette.textPrimary,
          ),
        ),
      ],
    );
  }
}
