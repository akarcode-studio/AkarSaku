import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_tokens.dart';

/// Kartu kaca buram — HANYA untuk Hero Jatah Harian (DESIGN.md §1).
class FrostedHeroCard extends StatelessWidget {
  const FrostedHeroCard({
    super.key,
    required this.child,
    this.accent = AppTokens.brandEmerald,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;

  /// Warna aksen tint (Emerald aman, Amber waspada, Rose defisit).
  final Color accent;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppTokens.radiusHero);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: AppTokens.frostedBlur,
          sigmaY: AppTokens.frostedBlur,
        ),
        child: AnimatedContainer(
          duration: AppTokens.motionSlow,
          curve: AppTokens.motionCurve,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                accent.withValues(alpha: isDark ? 0.22 : 0.16),
                (isDark ? Colors.white : Colors.white).withValues(
                  alpha: isDark ? 0.04 : 0.55,
                ),
              ],
            ),
            border: Border.all(
              color: (isDark ? Colors.white : Colors.white).withValues(
                alpha: isDark ? 0.10 : 0.6,
              ),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
