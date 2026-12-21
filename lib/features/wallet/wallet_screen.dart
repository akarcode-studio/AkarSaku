import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/utils/currency_input_formatter.dart';
import '../../core/widgets/bento_card.dart';
import '../../core/widgets/formatters.dart';
import '../../shared/i18n/app_text.dart';
import 'wallet_editor_sheet.dart';
import '../../core/theme/akar_icons.dart';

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
  static const Curve _iosCurve = Curves.easeOutCubic;
  static const Duration _animDuration = Duration(milliseconds: 340);
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // Tarikan ke bawah di puncak (overscroll) merenggangkan tumpukan kartu.
  double get _stretch => _scroll.hasClients && _scroll.offset < 0
      ? (-_scroll.offset * 0.15).clamp(0.0, 24.0)
      : 0.0;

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

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.of(context).padding.top + 14,
        16,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Net Worth + Currency Toggle + Selesai button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL NET WORTH',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: p.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        state.showUsd
                            ? AkarFormat.usd(
                                state.totalBalance,
                                masked: state.privacyMode,
                              )
                            : AkarFormat.rupiah(
                                state.totalBalance,
                                masked: state.privacyMode,
                              ),
                        maxLines: 1,
                        style: AkarFormat.tabularStyle.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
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
                  else ...[
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        state.toggleShowUsd();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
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
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        WalletEditorSheet.show(context, state: state);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: p.accent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(AkarIcons.add, size: 15, color: p.onAccent),
                            const SizedBox(width: 4),
                            Text(
                              'Tambah',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: p.onAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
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

          // Hanya tumpukan kartu yang di-scroll; header di atas tetap.
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                // Jarak antar kartu menyesuaikan ruang: kartu sedikit = lebih lega.
                final double collapsedOverlap = wallets.length < 2
                    ? 64.0
                    : ((box.maxHeight - 118 - cardHeight - 24) /
                              (wallets.length - 1))
                          .clamp(64.0, 110.0);
                final double collapsedHeight =
                    cardHeight + (wallets.length - 1) * collapsedOverlap + 24;
                final double stackHeight = wallets.isEmpty
                    ? 120.0
                    : (isExpanded
                          ? (collapsedHeight > 560.0 ? collapsedHeight : 560.0)
                          : collapsedHeight);
                return SingleChildScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.only(bottom: 118),
                  child: wallets.isEmpty
                      ? BentoCard(
                          palette: p,
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            children: [
                              Icon(AkarIcons.wallet, size: 40, color: p.accent),
                              const SizedBox(height: 10),
                              Text(
                                'Belum ada rekening atau kartu',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Tambahkan rekening bank, e-wallet, kartu kredit, atau dompet tunai dengan desain & foto latar pilihanmu.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: p.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: p.accent,
                                  foregroundColor: p.onAccent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: () => WalletEditorSheet.show(
                                  context,
                                  state: state,
                                ),
                                icon: const Icon(AkarIcons.add, size: 18),
                                label: const Text(
                                  'Tambah Rekening / Kartu',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                        )
                      : SizedBox(
                          height: stackHeight,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              // Detail Panel di bawah kartu yang sedang terbuka (GPU slide + fade)
                              Positioned(
                                top: cardHeight + 14,
                                left: 0,
                                right: 0,
                                child: AnimatedSlide(
                                  duration: _animDuration,
                                  curve: _iosCurve,
                                  offset: isExpanded
                                      ? Offset.zero
                                      : const Offset(0, 0.08),
                                  child: AnimatedOpacity(
                                    duration: const Duration(milliseconds: 240),
                                    opacity: isExpanded ? 1.0 : 0.0,
                                    child: IgnorePointer(
                                      ignoring: !isExpanded,
                                      child: RepaintBoundary(
                                        child: selectedWallet != null
                                            ? _ExpandedWalletDetail(
                                                wallet: selectedWallet,
                                                state: state,
                                                palette: p,
                                                onDeleted: () => setState(
                                                  () => _selectedCardId = null,
                                                ),
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // Kartu Visual Persisten — 100% GPU-composited Transform + RepaintBoundary
                              ...List.generate(wallets.length, (index) {
                                final wallet = wallets[index];
                                final isThisSelected =
                                    wallet.id == _selectedCardId;

                                double topOffset;
                                double scale;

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
                                }

                                return Positioned(
                                  key: ValueKey(wallet.id),
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  child: TweenAnimationBuilder<Offset>(
                                    tween: Tween<Offset>(
                                      end: Offset(topOffset, scale),
                                    ),
                                    duration: _animDuration,
                                    curve: _iosCurve,
                                    builder: (context, anim, child) =>
                                        Transform.translate(
                                          offset: Offset(0, anim.dx),
                                          child: Transform.scale(
                                            scale: anim.dy,
                                            alignment: Alignment.topCenter,
                                            child: child,
                                          ),
                                        ),
                                    child: ListenableBuilder(
                                      listenable: _scroll,
                                      builder: (context, child) {
                                        final dy = isExpanded
                                            ? 0.0
                                            : index * _stretch;
                                        return dy == 0.0
                                            ? child!
                                            : Transform.translate(
                                                offset: Offset(0, dy),
                                                child: child,
                                              );
                                      },
                                      child: _Pressable(
                                        onTap: () {
                                          HapticFeedback.mediumImpact();
                                          final opening = !isThisSelected;
                                          setState(() {
                                            _selectedCardId = opening
                                                ? wallet.id
                                                : null;
                                          });
                                          if (opening &&
                                              _scroll.hasClients &&
                                              _scroll.offset > 0) {
                                            _scroll.animateTo(
                                              0,
                                              duration: _animDuration,
                                              curve: _iosCurve,
                                            );
                                          }
                                        },
                                        child: RepaintBoundary(
                                          child: _VisualWalletCard(
                                            wallet: wallet,
                                            masked: state.privacyMode,
                                            showUsd: state.showUsd,
                                            height: cardHeight,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Umpan balik sentuh: kartu sedikit mengecil & terangkat saat ditekan.
class _Pressable extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;
  const _Pressable({required this.onTap, required this.child});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        offset: _down ? const Offset(0, -0.015) : Offset.zero,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          scale: _down ? 0.97 : 1.0,
          child: widget.child,
        ),
      ),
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
    final imagePath = wallet.cardImagePath;
    final hasImage = imagePath != null && imagePath.isNotEmpty;
    String money(int v) => showUsd
        ? AkarFormat.usd(v, masked: masked)
        : AkarFormat.rupiah(v, masked: masked);

    return Container(
      height: height,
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
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasImage)
              Image.file(
                File(imagePath),
                fit: BoxFit.cover,
                cacheWidth: 900,
                errorBuilder: (_, _, _) => CustomPaint(
                  painter: CardPatternPainter(wallet.cardBackground),
                ),
              ),
            if (hasImage)
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.30),
                      Colors.black.withValues(alpha: 0.62),
                    ],
                  ),
                ),
              )
            else
              CustomPaint(painter: CardPatternPainter(wallet.cardBackground)),
            Padding(
              padding: const EdgeInsets.all(20),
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
                                color: Colors.white.withValues(alpha: 0.78),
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
                      if (wallet.isCreditCard)
                        Text(
                          wallet.availableLimit == null
                              ? 'Tagihan · limit belum diisi'
                              : 'Sisa limit · tagihan ${money(wallet.outstanding)} '
                                    'dari ${money(wallet.creditLimit!)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          money(
                            wallet.isCreditCard
                                ? (wallet.availableLimit ?? wallet.outstanding)
                                : wallet.balance,
                          ),
                          maxLines: 1,
                          style: AkarFormat.tabularStyle.copyWith(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            wallet.maskedNumber,
                            style: AkarFormat.tabularStyle.copyWith(
                              color: Colors.white.withValues(alpha: 0.82),
                              fontSize: 12.5,
                              letterSpacing: 1.2,
                            ),
                          ),
                          Text(
                            'EXP ${wallet.expiry}',
                            style: AkarFormat.tabularStyle.copyWith(
                              color: Colors.white.withValues(alpha: 0.78),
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
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandedWalletDetail extends StatelessWidget {
  final WalletCardModel wallet;
  final AkarSakuUiState state;
  final AkarPalette palette;
  final VoidCallback onDeleted;

  const _ExpandedWalletDetail({
    required this.wallet,
    required this.state,
    required this.palette,
    required this.onDeleted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Aksi Cepat: Edit & Kustomisasi Kartu + Hapus Rekening
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () => WalletEditorSheet.show(
                  context,
                  state: state,
                  existing: wallet.pocketCards?.first ?? wallet,
                ),
                icon: const Icon(AkarIcons.edit, size: 16),
                label: const Text(
                  'Edit & Kustomisasi Kartu',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: context.str('Hapus Rekening'),
              style: IconButton.styleFrom(
                foregroundColor: AkarSemanticColors.danger,
                backgroundColor: AkarSemanticColors.danger.withValues(
                  alpha: 0.14,
                ),
              ),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: palette.card,
                    title: Text(
                      'Hapus Rekening?',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    content: Text(
                      'Rekening "${wallet.name}" akan dihapus dari daftar dompetmu.',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Batal'),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AkarSemanticColors.danger,
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Hapus'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  state.onDeleteWallet?.call(wallet.id);
                  onDeleted();
                }
              },
              icon: const Icon(AkarIcons.delete, size: 18),
            ),
          ],
        ),
        const SizedBox(height: 10),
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
                onPressed: () async {
                  final targetWallet = wallet.pocketCards?.first ?? wallet;
                  final ctrl = TextEditingController(
                    text: formatRupiahInput(targetWallet.balance),
                  );
                  final actual = await showDialog<int>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: palette.card,
                      title: Text(
                        'Cocokkan Saldo ${targetWallet.name}',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Masukkan saldo aktual di m-banking / aplikasi bank kamu. Selisih akan dicatat otomatis.',
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: ctrl,
                            autofocus: true,
                            keyboardType: const TextInputType.numberWithOptions(
                              signed: true,
                            ),
                            inputFormatters: const [
                              RupiahInputFormatter(allowNegative: true),
                            ],
                            style: AkarFormat.tabularStyle.copyWith(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                            decoration: InputDecoration(
                              labelText: ctx.str('Saldo Aktual (Rp)'),
                              prefixText: 'Rp ',
                              filled: true,
                              fillColor: palette.cardElevated,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Batal'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccent,
                          ),
                          onPressed: () => Navigator.pop(
                            ctx,
                            parseRupiahInput(ctrl.text, allowNegative: true),
                          ),
                          child: const Text('Cocokkan'),
                        ),
                      ],
                    ),
                  );
                  ctrl.dispose();
                  if (actual == null) return;
                  state.onReconcileWallet?.call(
                    walletId: targetWallet.id,
                    actualBalance: actual,
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Saldo ${targetWallet.name} berhasil dicocokkan 100%',
                      ),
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

        // Grouped Multi-Pocket Panel khusus Bank Jago (termasuk tombol + Tambah Kantong)
        if (wallet.bankCode == 'JAGO' || wallet.pocketCards != null) ...[
          const SizedBox(height: 10),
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
                      wallet.pocketCards != null
                          ? 'Kantong Bank Jago (${wallet.pocketCards!.length})'
                          : 'Kantong Bank Jago',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: palette.textPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => WalletEditorSheet.show(
                        context,
                        state: state,
                        presetName: 'Jago - ',
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              AkarIcons.add,
                              size: 14,
                              color: palette.accent,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'Tambah Kantong',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: palette.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (wallet.pocketCards == null)
                  Text(
                    'Tambahkan kantong atau 4 kartu Jago kamu di sini agar tergabung rapi dalam satu tumpukan Bank Jago.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: palette.textSecondary,
                    ),
                  )
                else
                  ...wallet.pocketCards!.map(
                    (pk) => InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => WalletEditorSheet.show(
                        context,
                        state: state,
                        existing: pk,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pk.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    pk.maskedNumber,
                                    style: AkarFormat.tabularStyle.copyWith(
                                      fontSize: 11,
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              AkarFormat.rupiah(
                                pk.balance,
                                masked: state.privacyMode,
                              ),
                              style: AkarFormat.tabularStyle.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              AkarIcons.chevronRight,
                              size: 16,
                              color: palette.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
