import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../providers/customization_provider.dart';
import '../i18n/app_text.dart';

class CapsuleNavItem {
  const CapsuleNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Navigasi bawah kapsul mengambang (blur 20) dengan 4 tab + FAB `+` di tengah:
/// `[Hari Ini] [Dompet] (+) [Komitmen] [Bedah]`.
class FloatingCapsuleNavBar extends StatelessWidget {
  const FloatingCapsuleNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    required this.onCenterTap,
    this.onCenterLongPress,
  }) : assert(items.length == 4);

  static List<CapsuleNavItem> itemsFor(AppLocale loc) => [
    CapsuleNavItem(
      icon: Icons.wb_sunny_outlined,
      activeIcon: Icons.wb_sunny,
      label: tr(loc, 'Hari Ini', 'Today'),
    ),
    CapsuleNavItem(
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet,
      label: tr(loc, 'Dompet', 'Wallet'),
    ),
    CapsuleNavItem(
      icon: Icons.event_note_outlined,
      activeIcon: Icons.event_note,
      label: tr(loc, 'Komitmen', 'Plan'),
    ),
    CapsuleNavItem(
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights,
      label: tr(loc, 'Bedah', 'Insights'),
    ),
  ];

  static const defaultItems = [
    CapsuleNavItem(
      icon: Icons.wb_sunny_outlined,
      activeIcon: Icons.wb_sunny,
      label: 'Hari Ini',
    ),
    CapsuleNavItem(
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet,
      label: 'Dompet',
    ),
    CapsuleNavItem(
      icon: Icons.event_note_outlined,
      activeIcon: Icons.event_note,
      label: 'Komitmen',
    ),
    CapsuleNavItem(
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights,
      label: 'Bedah',
    ),
  ];

  final List<CapsuleNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onCenterTap;
  final VoidCallback? onCenterLongPress;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppTokens.radiusPill);

    final primary = Theme.of(context).colorScheme.primary;

    Widget tab(int i) {
      final item = items[i];
      final active = i == currentIndex;
      final color = active ? primary : t.textMuted;
      return Expanded(
        child: Semantics(
          selected: active,
          button: true,
          label: item.label,
          child: InkResponse(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap(i);
            },
            radius: 32,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: AppTokens.motionFast,
                    curve: AppTokens.motionCurve,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? primary.withValues(alpha: 0.14)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                    ),
                    child: AnimatedScale(
                      scale: active ? 1.06 : 1.0,
                      duration: AppTokens.motionFast,
                      curve: AppTokens.motionCurve,
                      child: AnimatedSwitcher(
                        duration: AppTokens.motionFast,
                        switchInCurve: AppTokens.motionCurve,
                        child: Icon(
                          active ? item.activeIcon : item.icon,
                          key: ValueKey(active),
                          color: color,
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AppTokens.frostedBlur,
            sigmaY: AppTokens.frostedBlur,
          ),
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: radius,
              color: t.bgCard.withValues(alpha: isDark ? 0.62 : 0.72),
              border: Border.all(color: t.borderSubtle),
            ),
            child: Row(
              children: [
                tab(0),
                tab(1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Semantics(
                    button: true,
                    label: 'Catat transaksi',
                    child: Material(
                      color: primary,
                      shape: const CircleBorder(),
                      elevation: 0,
                      child: InkWell(
                        key: const Key('capsule-fab'),
                        customBorder: const CircleBorder(),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          onCenterTap();
                        },
                        onLongPress: onCenterLongPress == null
                            ? null
                            : () {
                                HapticFeedback.mediumImpact();
                                onCenterLongPress!();
                              },
                        child: const SizedBox(
                          width: 52,
                          height: 52,
                          child: Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                tab(2),
                tab(3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
