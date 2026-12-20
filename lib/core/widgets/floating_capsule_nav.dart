import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/i18n/app_text.dart';

import 'package:flutter/services.dart';

import '../theme/akarsaku_theme.dart';
import 'frosted_surface.dart';
import '../../core/theme/akar_icons.dart';

class FloatingCapsuleNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onFabTap;
  final VoidCallback onFabLongPress;
  final AkarPalette palette;
  final bool isEnglish;

  const FloatingCapsuleNav({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onFabTap,
    required this.onFabLongPress,
    required this.palette,
    this.isEnglish = false,
  });

  @override
  Widget build(BuildContext context) {
    final labels = isEnglish
        ? const ['Today', 'Wallet', 'Bills', 'Insights']
        : const ['Hari Ini', 'Dompet', 'Komitmen', 'Bedah'];

    final icons = const [
      Icons.today_rounded,
      AkarIcons.wallet,
      Icons.event_repeat_rounded,
      Icons.insights_rounded,
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      child: SizedBox(
        height: 68,
        child: FrostedSurface(
          borderRadius: BorderRadius.circular(34),
          blurSigma: 20,
          tintColor: palette.isDark
              ? const Color(0xFF101815).withValues(alpha: 0.82)
              : Colors.white.withValues(alpha: 0.85),
          borderColor: palette.isDark
              ? Colors.white.withValues(alpha: 0.10)
              : Colors.black.withValues(alpha: 0.08),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              _NavItem(
                icon: icons[0],
                label: labels[0],
                active: currentIndex == 0,
                palette: palette,
                onTap: () => onTabSelected(0),
              ),
              _NavItem(
                icon: icons[1],
                label: labels[1],
                active: currentIndex == 1,
                palette: palette,
                onTap: () => onTabSelected(1),
              ),
              // Center FAB (+) — Tap: Catat Cepat, Long-Press: Impor PDF
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    onFabTap();
                  },
                  onLongPress: () {
                    HapticFeedback.heavyImpact();
                    onFabLongPress();
                  },
                  child: Tooltip(
                    message: context.str('Tap: Catat Cepat · Tahan: Impor PDF'),
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            palette.accent,
                            palette.accent.withValues(alpha: 0.80),
                          ],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: palette.accent.withValues(alpha: 0.38),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        AkarIcons.add,
                        color: palette.onAccent,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
              _NavItem(
                icon: icons[2],
                label: labels[2],
                active: currentIndex == 2,
                palette: palette,
                onTap: () => onTabSelected(2),
              ),
              _NavItem(
                icon: icons[3],
                label: labels[3],
                active: currentIndex == 3,
                palette: palette,
                onTap: () => onTabSelected(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final AkarPalette palette;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = active ? palette.accent : palette.textSecondary;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: const Cubic(0.32, 0.72, 0, 1),
          decoration: BoxDecoration(
            color: active
                ? palette.accent.withValues(alpha: palette.isDark ? 0.16 : 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 21, color: fg),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
