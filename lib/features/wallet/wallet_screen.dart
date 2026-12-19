import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/i18n/app_text.dart';

import 'package:flutter/services.dart';

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/bento_card.dart';
import '../../core/widgets/formatters.dart';

/// Layar Dompet — Apple Wallet Vertical Stacked Card Deck (60/120fps GPU-composited).
/// Kartu persisten di widget tree dan hanya menganimasikan posisi & skala dengan kurva iOS.
class WalletScreen extends StatefulWidget {
  final AkarSakuUiState state;

  const WalletScreen({super.key, required this.state});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  String? _selectedCardId;
  static const Curve _iosCurve = Cubic(0.32, 0.72, 0, 1);
  static const Duration _animDuration = Duration(milliseconds: 440);

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final p = state.palette;
    final wallets = state.wallets;
    final selectedWallet = _selectedCardId == null
        ? null
        : wallets.where((w) => w.id == _selectedCardId).firstOrNull;
    final isExpanded = selectedWallet != null;

    // Hitung tinggi area tumpukan agar responsif
    const double cardHeight = 192.0;
    const double collapsedOverlap = 64.0;
    final double stackHeight = wallets.isEmpty
        ? 120.0
        : (isExpanded
              ? 560.0
              : cardHeight + (wallets.length - 1) * collapsedOverlap + 24);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.of(context).padding.top + 14,
        16,
        118,
      ),
      children: [
        // Header Net Worth + Currency Toggle + Selesai button
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL NET WORTH',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  state.showUsd
                      ? AkarFormat.usd(
                          state.totalBalance,
                          masked: state.privacyMode,
                        )
                      : AkarFormat.rupiah(
                          state.totalBalance,
                          masked: state.privacyMode,
                        ),
                  style: AkarFormat.tabularStyle.copyWith(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                if (isExpanded)
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setState(() => _selectedCardId = null);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Selesai',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: p.onAccent,
                        ),
                      ),
                    ),
                  )
                else
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      state.toggleShowUsd();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(
                        state.showUsd ? 'USD ⇄ IDR' : 'IDR ⇄ USD',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: p.accent,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          isExpanded
              ? 'Ketuk "Selesai" atau tumpukan bawah untuk menutup'
              : 'Ketuk kartu mana saja untuk detail & rekonsiliasi saldo',
          style: TextStyle(fontSize: 12, color: p.textSecondary),
        ),
        const SizedBox(height: 18),

        // APPLE WALLET VERTICAL STACK AREA
        AnimatedContainer(
          duration: _animDuration,
          curve: _iosCurve,
          height: stackHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Detail Panel di bawah kartu yang sedang terbuka
              AnimatedPositioned(
                duration: _animDuration,
                curve: _iosCurve,
                top: isExpanded ? cardHeight + 14 : cardHeight + 60,
                left: 0,
                right: 0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 280),
                  opacity: isExpanded ? 1.0 : 0.0,
                  child: IgnorePointer(
                    ignoring: !isExpanded,
                    child: selectedWallet != null
                        ? _ExpandedWalletDetail(
                            wallet: selectedWallet,
                            state: state,
                            palette: p,
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),

              // 5 Kartu Visual Persisten di DOM
              ...List.generate(wallets.length, (index) {
                final wallet = wallets[index];
                final isThisSelected = wallet.id == _selectedCardId;

                double topOffset;
                double scale;
                double opacity = 1.0;

                if (!isExpanded) {
                  topOffset = index * collapsedOverlap;
                  scale = 1.0;
                } else if (isThisSelected) {
                  topOffset = 0.0;
                  scale = 1.0;
                } else {
                  // Kartu lain merapat rapi jadi tumpukan mini di bawah
                  final otherIndex = wallets
                      .where((w) => w.id != _selectedCardId)
                      .toList()
                      .indexWhere((w) => w.id == wallet.id);
                  topOffset = 468.0 + (otherIndex * 14.0);
                  scale = 0.94 - (otherIndex * 0.015);
                  opacity = 0.92;
                }

                return AnimatedPositioned(
                  key: ValueKey(wallet.id),
                  duration: _animDuration,
                  curve: _iosCurve,
                  top: topOffset,
                  left: 0,
                  right: 0,
                  child: AnimatedScale(
                    duration: _animDuration,
                    curve: _iosCurve,
                    scale: scale,
                    alignment: Alignment.topCenter,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 260),
                      opacity: opacity,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          setState(() {
                            if (isThisSelected) {
                              _selectedCardId = null;
                            } else {
                              _selectedCardId = wallet.id;
                            }
                          });
                        },
                        child: _VisualWalletCard(
                          wallet: wallet,
                          masked: state.privacyMode,
                          showUsd: state.showUsd,
                          height: cardHeight,
                        ),
                      ),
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

class _VisualWalletCard extends StatelessWidget {
  final WalletCardModel wallet;
  final bool masked;
  final bool showUsd;
  final double height;

  const _VisualWalletCard({
    required this.wallet,
    required this.masked,
    required this.showUsd,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: wallet.gradient,
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.18),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wallet.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    Text(
                      wallet.subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${wallet.completeness}%',
                  style: AkarFormat.tabularStyle.copyWith(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                showUsd
                    ? AkarFormat.usd(wallet.balance, masked: masked)
                    : AkarFormat.rupiah(wallet.balance, masked: masked),
                style: AkarFormat.tabularStyle.copyWith(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    wallet.maskedNumber,
                    style: AkarFormat.tabularStyle.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12.5,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    'EXP ${wallet.expiry}',
                    style: AkarFormat.tabularStyle.copyWith(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExpandedWalletDetail extends StatelessWidget {
  final WalletCardModel wallet;
  final AkarSakuUiState state;
  final AkarPalette palette;

  const _ExpandedWalletDetail({
    required this.wallet,
    required this.state,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Strip Kesehatan Akun & Rekonsiliasi
        BentoCard(
          palette: palette,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kelengkapan Catatan: ${wallet.completeness}%',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: wallet.completeness / 100,
                        minHeight: 6,
                        backgroundColor: palette.cardElevated,
                        valueColor: const AlwaysStoppedAnimation(
                          AkarSemanticColors.safe,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.tonal(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Saldo ${wallet.name} sudah cocok 100%'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                child: const Text('Cocokkan', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Smart Panel khusus Kartu Kredit
        if (wallet.isCreditCard)
          BentoCard(
            palette: palette,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Smart Credit Card Panel',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: palette.textPrimary,
                      ),
                    ),
                    Text(
                      'Jatuh tempo ${wallet.dueDaysLeft}h lagi',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AkarSemanticColors.safe,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Sisa Cap Reward: ${AkarFormat.rupiah((wallet.rewardCapMax ?? 0) - (wallet.rewardCapUsed ?? 0), masked: state.privacyMode)} bulan ini',
                  style: TextStyle(fontSize: 12, color: palette.textSecondary),
                ),
                const SizedBox(height: 6),
                Text(
                  'ⓘ Pembayaran tagihan CC dicatat sebagai Transfer agar tidak double-counting pengeluaran.',
                  style: TextStyle(fontSize: 11, color: palette.textMuted),
                ),
              ],
            ),
          ),

        // Grouped Multi-Pocket Panel khusus Bank Jago
        if (wallet.pockets != null)
          BentoCard(
            palette: palette,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rincian 4 Pocket Bank Jago',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ...wallet.pockets!.map(
                  (pk) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          pk['name'] as String,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: palette.textSecondary,
                          ),
                        ),
                        Text(
                          AkarFormat.rupiah(
                            pk['balance'] as int,
                            masked: state.privacyMode,
                          ),
                          style: AkarFormat.tabularStyle.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
