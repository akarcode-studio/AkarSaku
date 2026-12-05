import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';
import '../../shared/models/account.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/widgets/privacy_amount_text.dart';
import '../../shared/widgets/screen_scaffold.dart';
import '../../shared/widgets/ui_states.dart';
import 'add_account_sheet.dart';

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(financeProvider);
    final t = context.tokens;
    final accounts = s.sortedAccounts;
    final idr = accounts.where((a) => a.currency == 'IDR');
    final assets = idr
        .where((a) => a.balance > 0)
        .fold<int>(0, (x, a) => x + a.balance);
    final liabilities = idr
        .where((a) => a.balance < 0)
        .fold<int>(0, (x, a) => x - a.balance);
    final completeness = accounts.isEmpty
        ? 0
        : accounts.fold<int>(0, (x, a) => x + a.completenessPct) ~/
              accounts.length;

    if (accounts.isEmpty) {
      return TabScreen(
        title: 'Dompet',
        children: [
          EmptyState(
            icon: Icons.account_balance_wallet_rounded,
            message: 'Belum ada rekening. Tambahkan rekening, e-wallet, atau kartu kreditmu dulu.',
            ctaLabel: 'Tambah akun',
            onCta: () => showAddAccountSheet(context),
          ),
        ],
      );
    }

    return TabScreen(
      title: 'Dompet',
      children: [
        BentoCard(
          title: 'Net Worth',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: PrivacyAmountText(
                  assets - liabilities,
                  key: const Key('net-worth'),
                  fit: true,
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
          height: 176,
          child: ReorderableListView.builder(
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
            itemBuilder: (context, i) => ReorderableDelayedDragStartListener(
              key: ValueKey(accounts[i].id),
              index: i,
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: VisualCard(account: accounts[i]),
              ),
            ),
          ),
        ),
        Text(
          'Tekan lama kartu untuk mengatur urutan.',
          style: TextStyle(color: t.textMuted, fontSize: 12),
        ),
        BentoCard(
          title: 'Kesehatan Akun',
          accent: completeness < 70 ? AppTokens.semanticAmber : null,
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
        BentoCard(
          title: 'Semua Rekening',
          child: Column(
            children: [
              for (final a in accounts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    a.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    a.type.label,
                    style: TextStyle(color: t.textMuted),
                  ),
                  trailing: PrivacyAmountText(
                    a.balance,
                    currency: a.currency,
                    color: a.balance < 0 ? AppTokens.semanticRose : null,
                    style: const TextStyle(fontWeight: FontWeight.w700),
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

/// Kartu visual (solid gradient, bukan blur).
class VisualCard extends StatelessWidget {
  const VisualCard({super.key, required this.account});
  final Account account;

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
    return Container(
      width: 260,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.radiusBento),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientFor(account.cardTheme),
        ),
      ),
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
                style: white.copyWith(fontSize: 11, color: Colors.white70),
              ),
            ],
          ),
          const Spacer(),
          PrivacyAmountText(
            account.balance,
            currency: account.currency,
            fit: true,
            style: white.copyWith(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                account.maskedNumber ?? '',
                style: white.copyWith(color: Colors.white70, letterSpacing: 1),
              ),
              const Spacer(),
              if (account.expiry != null)
                Text(
                  account.expiry!,
                  style: white.copyWith(color: Colors.white70),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
