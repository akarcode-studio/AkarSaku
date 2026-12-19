import 'package:material_ui/material_ui.dart';

import '../theme/akarsaku_theme.dart';

/// Solid BentoCard — TANPA BackdropFilter agar scroll panjang tetap 60/120Hz mulus.
class BentoCard extends StatelessWidget {
  final Widget child;
  final AkarPalette palette;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;

  const BentoCard({
    super.key,
    required this.child,
    required this.palette,
    this.padding,
    this.radius = 22,
    this.onTap,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final bg = color ?? palette.card;
    final effectivePadding =
        padding ?? EdgeInsets.all(palette.density.cardPadding);

    final container = Container(
      padding: effectivePadding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? palette.border, width: 1),
        boxShadow: palette.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: child,
    );

    if (onTap == null) return container;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: container,
      ),
    );
  }
}
