import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../../core/utils/card_number.dart';
import '../../router/app_router.dart';
import '../../shared/models/account.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/widgets/privacy_amount_text.dart';
import '../../shared/widgets/screen_scaffold.dart';
import '../../shared/widgets/ui_states.dart';
import '../capture/capture_bottom_sheet.dart';
import 'add_account_sheet.dart';
import 'domain/exchange_rate_service.dart';
import 'domain/split_bill_provider.dart';
import 'widgets/card_customize_sheet.dart';
import 'widgets/credit_card_smart_panel.dart';
import 'widgets/exchange_rate_sheet.dart';
import 'widgets/reconcile_balance_sheet.dart';
import '../../shared/i18n/app_text.dart';

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(financeProvider);
    final fx = ref.watch(exchangeRateProvider);
    final t = context.tokens;
    final accounts = s.sortedAccounts;

    var assets = 0;
    var liabilities = 0;
    for (final a in accounts) {
      final idrBalance = fx.convertToIdr(a.balance, a.currency);
      if (idrBalance > 0) {
        assets += idrBalance;
      } else if (idrBalance < 0) {
        liabilities += -idrBalance;
      }
    }

    final completeness = accounts.isEmpty
        ? 0
        : accounts.fold<int>(0, (x, a) => x + a.completenessPct) ~/
              accounts.length;

    if (!s.isLoaded) {
      return const TabScreen(title: 'Dompet', children: [BentoSkeletonList()]);
    }

    if (accounts.isEmpty) {
      return TabScreen(
        title: 'Dompet',
        children: [
          EmptyState(
            icon: Icons.account_balance_wallet_rounded,
            message: 'Belum ada rekening. Tambahkan rekening, e-wallet, atau kartu kreditmu dulu.',
            ctaLabel: 'Tambah akun',
            onCta: () => showAddAccountSheet(context),
            secondaryCtaLabel: 'Impor e-Statement PDF',
            onSecondaryCta: () =>
                CaptureBottomSheet.show(context, initialTab: 1),
          ),
        ],
      );
    }

    return TabScreen(
      title: 'Dompet',
      children: [
        BentoCard(
          title: 'Net Worth',
          trailing: InkWell(
            key: const Key('open-fx-sheet'),
            borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            onTap: () => ExchangeRateSheet.show(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: t.borderSubtle,
                borderRadius: BorderRadius.circular(AppTokens.radiusPill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.currency_exchange_rounded, size: 13),
                  const SizedBox(width: 4),
                  Text(
                    fx.hasManualOverrides ? 'Kurs Manual' : 'Kurs Auto',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: PrivacyAmountText(
                  assets - liabilities,
                  key: const Key('net-worth'),
                  fit: true,
                  animated: true,
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _Mini(
                      label: 'Aset',
                      amount: assets,
                      color: AppTokens.brandEmerald,
                    ),
                  ),
                  Expanded(
                    child: _Mini(
                      label: 'Utang',
                      amount: liabilities,
                      color: AppTokens.semanticRose,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(
          height: 184,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = accounts.length == 1
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 28).clamp(280.0, 380.0);
              return ReorderableListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: accounts.length,
                buildDefaultDragHandles: false,
                proxyDecorator: (child, _, _) =>
                    Material(color: Colors.transparent, child: child),
                onReorderStart: (_) => HapticFeedback.mediumImpact(),
                onReorderItem: (oldIndex, newIndex) {
                  final ids = accounts.map((a) => a.id).toList();
                  ids.insert(newIndex, ids.removeAt(oldIndex));
                  ref.read(financeProvider.notifier).reorderAccounts(ids);
                },
                itemBuilder: (context, i) =>
                    ReorderableDelayedDragStartListener(
                      key: ValueKey(accounts[i].id),
                      index: i,
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: i == accounts.length - 1 ? 0 : 12,
                        ),
                        child: VisualCard(
                          account: accounts[i],
                          width: cardWidth,
                          onTap: () =>
                              CardCustomizeSheet.show(context, accounts[i]),
                        ),
                      ),
                    ),
              );
            },
          ),
        ),
        Text(
          'Ketuk kartu untuk kustomisasi · Tekan lama untuk atur urutan.',
          style: TextStyle(color: t.textMuted, fontSize: 12),
        ),
        BentoCard(
          title: 'Kesehatan Akun',
          accent: completeness < 70 ? AppTokens.semanticAmber : null,
          trailing: accounts.isEmpty
              ? null
              : TextButton(
                  key: const Key('open-reconcile-sheet'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => ReconcileBalanceSheet.show(context),
                  child: const Text('Cocokkan Saldo'),
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$completeness% catatan lengkap',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                child: LinearProgressIndicator(
                  value: completeness / 100,
                  minHeight: 8,
                  color: completeness < 70
                      ? AppTokens.semanticAmber
                      : AppTokens.brandEmerald,
                  backgroundColor: t.borderSubtle,
                ),
              ),
            ],
          ),
        ),
        const CreditCardSmartPanel(),
        BentoCard(
          title: 'Patungan & Piutang Teman',
          onTap: () => context.push(AppRoutes.splitBill),
          trailing: const Icon(Icons.chevron_right_rounded, size: 18),
          child: Row(
            children: [
              const Icon(
                Icons.groups_rounded,
                size: 20,
                color: AppTokens.brandEmerald,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Kelola split bill & tagihan patungan',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              PrivacyAmountText(
                ref
                    .watch(splitBillProvider)
                    .fold<int>(0, (sum, b) => sum + b.unpaidReceivable),
                compact: true,
                color: AppTokens.semanticAmber,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        BentoCard(
          title: 'Semua Rekening',
          child: Column(
            children: [
              for (final a in accounts)
                Dismissible(
                  key: ValueKey('del-acc-${a.id}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTokens.semanticRose,
                      borderRadius: BorderRadius.circular(
                        AppTokens.radiusSmall,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Hapus',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  confirmDismiss: (_) async {
                    HapticFeedback.mediumImpact();
                    final choice = await showDialog<String>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Hapus Rekening?'),
                        content: Text(
                          'Pilih cara menghapus rekening "${a.name}":',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop('cancel'),
                            child: const Text('Batal'),
                          ),
                          OutlinedButton(
                            onPressed: () =>
                                Navigator.of(ctx).pop('account_only'),
                            child: const Text('Rekening Saja'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTokens.semanticRose,
                            ),
                            onPressed: () =>
                                Navigator.of(ctx).pop('with_transactions'),
                            child: const Text('Rekening & Mutasi'),
                          ),
                        ],
                      ),
                    );
                    if (choice == 'account_only' ||
                        choice == 'with_transactions') {
                      await ref
                          .read(financeProvider.notifier)
                          .deleteAccount(
                            a.id,
                            deleteTransactions: choice == 'with_transactions',
                          );
                      if (context.mounted) {
                        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                          SnackBar(
                            content: Text('Rekening "${a.name}" dihapus.'),
                          ),
                        );
                      }
                      return true;
                    }
                    return false;
                  },
                  onDismissed: (_) {},
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: () =>
                        ReconcileBalanceSheet.show(context, accountId: a.id),
                    title: Text(
                      a.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      a.lastReconciledAt == null
                          ? a.type.label
                          : '${a.type.label} · Cocok ${a.lastReconciledAt!.day}/${a.lastReconciledAt!.month}',
                      style: TextStyle(color: t.textMuted),
                    ),
                    trailing: PrivacyAmountText(
                      a.balance,
                      currency: a.currency,
                      color: a.balance < 0 ? AppTokens.semanticRose : null,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Geser rekening ke kiri untuk menghapus.',
                  style: TextStyle(color: t.textMuted, fontSize: 11),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('add-account'),
                  onPressed: () => showAddAccountSheet(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Tambah akun'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.amount, required this.color});
  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(color: context.tokens.textMuted, fontSize: 12),
      ),
      PrivacyAmountText(
        amount,
        compact: true,
        color: color,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ],
  );
}

/// Kartu visual (solid gradient + wallpaper opsional, bukan blur).
class VisualCard extends StatelessWidget {
  const VisualCard({
    super.key,
    required this.account,
    this.width = 310,
    this.onTap,
  });
  final Account account;
  final double width;
  final VoidCallback? onTap;

  static List<Color> gradientFor(String theme) => switch (theme) {
    'ocean' => const [Color(0xFF0EA5E9), Color(0xFF1E3A8A)],
    'sunset' => const [Color(0xFFF97316), Color(0xFFBE185D)],
    'midnight' => const [Color(0xFF312E81), Color(0xFF0B0C0E)],
    'gold' => const [Color(0xFFCA8A04), Color(0xFF713F12)],
    'slate' => const [Color(0xFF64748B), Color(0xFF1E293B)],
    _ => const [AppTokens.brandEmerald, AppTokens.brandDeep],
  };

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    final wallpaper = account.cardWallpaper;
    final isPattern =
        wallpaper == 'waves' || wallpaper == 'grid' || wallpaper == 'topo';
    final imageFile =
        wallpaper != null && !isPattern && File(wallpaper).existsSync()
        ? File(wallpaper)
        : null;

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTokens.radiusBento),
        child: Container(
          width: width,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientFor(account.cardTheme),
            ),
            image: imageFile == null
                ? null
                : DecorationImage(
                    image: FileImage(imageFile),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withValues(alpha: 0.42),
                      BlendMode.darken,
                    ),
                  ),
          ),
          child: Stack(
            children: [
              if (isPattern)
                Positioned.fill(
                  child: CustomPaint(painter: _CardPatternPainter(wallpaper!)),
                ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            account.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: white.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          account.type.label,
                          style: white.copyWith(
                            fontSize: 11,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    PrivacyAmountText(
                      account.balance,
                      currency: account.currency,
                      fit: true,
                      style: white.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          maskCardNumber(account.maskedNumber),
                          style: white.copyWith(
                            color: Colors.white70,
                            letterSpacing: 1,
                          ),
                        ),
                        const Spacer(),
                        if (account.expiry != null)
                          Text(
                            formatExpiry(account.expiry),
                            style: white.copyWith(color: Colors.white70),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardPatternPainter extends CustomPainter {
  const _CardPatternPainter(this.pattern);
  final String pattern;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    if (pattern == 'grid') {
      for (var x = 20.0; x < size.width; x += 24) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
      for (var y = 20.0; y < size.height; y += 24) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    } else if (pattern == 'topo') {
      for (var r = 28.0; r < size.width; r += 26) {
        canvas.drawCircle(
          Offset(size.width * 0.85, size.height * 0.2),
          r,
          paint,
        );
      }
    } else {
      // waves
      for (var i = 0; i < 4; i++) {
        final y = size.height * (0.28 + i * 0.18);
        final path = Path()
          ..moveTo(0, y)
          ..quadraticBezierTo(size.width * 0.25, y - 16, size.width * 0.5, y)
          ..quadraticBezierTo(size.width * 0.75, y + 16, size.width, y);
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CardPatternPainter oldDelegate) =>
      oldDelegate.pattern != pattern;
}
