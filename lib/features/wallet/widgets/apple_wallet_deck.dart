import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../../core/theme/app_tokens.dart';
import '../../../router/app_router.dart';
import '../../../shared/i18n/app_text.dart';
import '../../../shared/models/account.dart';
import '../../../shared/widgets/bento_card.dart';
import '../../../shared/widgets/privacy_amount_text.dart';
import '../wallet_screen.dart';
import 'card_customize_sheet.dart';
import 'reconcile_balance_sheet.dart';

/// Satu item dalam tumpukan Apple Wallet: bisa 1 rekening tunggal atau
/// 1 grup Multi-Pocket (mis. Bank Jago · 4 Pocket).
class WalletDeckGroup {
  const WalletDeckGroup({
    required this.id,
    required this.primary,
    required this.pockets,
  });

  final String id;
  final Account primary;
  final List<Account> pockets;

  bool get isMultiPocket => pockets.length > 1;

  int get totalBalance => pockets.fold<int>(0, (sum, acc) => sum + acc.balance);

  /// Representasi kartu gabungan untuk tampilan deck.
  Account get displayAccount => isMultiPocket
      ? primary.copyWith(
          name:
              '${primary.bankCode ?? primary.name} · ${pockets.length} Pocket',
          balance: totalBalance,
        )
      : primary;

  /// Kelompokkan rekening multi-pocket dengan `bankCode` yang sama (khusus
  /// bank digital seperti JAGO / SEABANK / SUPERBANK / JENIUS bila > 1 akun).
  static List<WalletDeckGroup> groupAccounts(List<Account> accounts) {
    const multiPocketBanks = {'JAGO', 'SEABANK', 'SUPERBANK', 'JENIUS'};
    final byBank = <String, List<Account>>{};
    final order = <String>[];

    for (final a in accounts) {
      final code = a.bankCode?.toUpperCase();
      final key =
          (a.type == AccountType.bank &&
              code != null &&
              multiPocketBanks.contains(code))
          ? 'group:$code'
          : 'single:${a.id}';
      if (!byBank.containsKey(key)) {
        order.add(key);
        byBank[key] = [];
      }
      byBank[key]!.add(a);
    }

    return [
      for (final k in order)
        WalletDeckGroup(id: k, primary: byBank[k]!.first, pockets: byBank[k]!),
    ];
  }
}

/// Apple Wallet Vertical Stacked Card Deck (DESIGN.md §4 & §5).
///
/// Kartu tersusun vertikal saling mengintip (`64px` peek). Tap kartu mana saja
/// untuk meluncur mulus ke atas (`Cubic(0.32, 0.72, 0.0, 1.0)`, 420ms),
/// menampilkan panel aksi & daftar Multi-Pocket bila ada.
class AppleWalletDeck extends StatefulWidget {
  const AppleWalletDeck({super.key, required this.accounts});
  final List<Account> accounts;

  @override
  State<AppleWalletDeck> createState() => _AppleWalletDeckState();
}

class _AppleWalletDeckState extends State<AppleWalletDeck> {
  String? _selectedGroupId;

  static const _cardHeight = 168.0;
  static const _peekOffset = 48.0;

  @override
  Widget build(BuildContext context) {
    final groups = WalletDeckGroup.groupAccounts(widget.accounts);
    if (groups.isEmpty) return const SizedBox.shrink();

    final selectedIndex = _selectedGroupId == null
        ? -1
        : groups.indexWhere((g) => g.id == _selectedGroupId);
    final isExpanded = selectedIndex >= 0;
    final selectedGroup = isExpanded ? groups[selectedIndex] : null;
    final t = context.tokens;

    final collapsedHeight =
        _cardHeight + ((groups.length - 1).clamp(0, 6) * _peekOffset);
    final stackHeight = isExpanded ? _cardHeight : collapsedHeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isExpanded)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Text(
                  selectedGroup!.displayAccount.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  key: const Key('wallet-deck-done'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedGroupId = null);
                  },
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Selesai'),
                ),
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return AnimatedContainer(
              duration: AppTokens.motionSlow,
              curve: AppTokens.motionIos,
              height: stackHeight,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var i = 0; i < groups.length; i++)
                    _DeckCardSlot(
                      key: ValueKey(groups[i].id),
                      group: groups[i],
                      index: i,
                      width: width,
                      cardHeight: _cardHeight,
                      peekOffset: _peekOffset,
                      isExpanded: isExpanded,
                      isSelected: i == selectedIndex,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(() {
                          _selectedGroupId = (i == selectedIndex)
                              ? null
                              : groups[i].id;
                        });
                      },
                    ),
                ],
              ),
            );
          },
        ),
        AnimatedSwitcher(
          duration: AppTokens.motionFast,
          switchInCurve: AppTokens.motionTab,
          child: selectedGroup == null
              ? Padding(
                  key: const ValueKey('deck-hint'),
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Ketuk kartu untuk membuka detail & kustomisasi.',
                    style: TextStyle(color: t.textMuted, fontSize: 12),
                  ),
                )
              : Padding(
                  key: ValueKey('detail-${selectedGroup.id}'),
                  padding: const EdgeInsets.only(top: 12),
                  child: _ExpandedCardPanel(group: selectedGroup),
                ),
        ),
      ],
    );
  }
}

class _DeckCardSlot extends StatelessWidget {
  const _DeckCardSlot({
    super.key,
    required this.group,
    required this.index,
    required this.width,
    required this.cardHeight,
    required this.peekOffset,
    required this.isExpanded,
    required this.isSelected,
    required this.onTap,
  });

  final WalletDeckGroup group;
  final int index;
  final double width;
  final double cardHeight;
  final double peekOffset;
  final bool isExpanded;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final top = isExpanded ? 0.0 : (index * peekOffset);
    final visible = !isExpanded || isSelected;

    return AnimatedPositioned(
      duration: AppTokens.motionSlow,
      curve: AppTokens.motionIos,
      top: top,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedOpacity(
          duration: AppTokens.motionFast,
          opacity: visible ? 1.0 : 0.0,
          child: AnimatedScale(
            duration: AppTokens.motionSlow,
            curve: AppTokens.motionIos,
            scale: visible ? 1.0 : 0.94,
            child: SizedBox(
              height: cardHeight,
              child: VisualCard(
                account: group.displayAccount,
                width: width,
                onTap: onTap,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpandedCardPanel extends StatelessWidget {
  const _ExpandedCardPanel({required this.group});
  final WalletDeckGroup group;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final acc = group.primary;
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.palette_outlined, size: 16),
                label: const Text('Kustomisasi'),
                onPressed: () => CardCustomizeSheet.show(context, acc),
              ),
              ActionChip(
                avatar: const Icon(Icons.fact_check_outlined, size: 16),
                label: const Text('Cocokkan Saldo'),
                onPressed: () => ReconcileBalanceSheet.show(context),
              ),
              ActionChip(
                avatar: const Icon(Icons.receipt_long_rounded, size: 16),
                label: const Text('Mutasi'),
                onPressed: () =>
                    context.push('${AppRoutes.mutations}?accountId=${acc.id}'),
              ),
            ],
          ),
          if (group.isMultiPocket) ...[
            const Divider(height: 20),
            Text(
              'Daftar Pocket (${group.pockets.length})',
              style: TextStyle(
                color: t.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            for (final pocket in group.pockets)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  pocket.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: PrivacyAmountText(
                  pocket.balance,
                  currency: pocket.currency,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () => CardCustomizeSheet.show(context, pocket),
              ),
          ],
        ],
      ),
    );
  }
}
