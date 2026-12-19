import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Hierarki Kaca Terbatas (blur 20): hanya dipakai untuk 3 elemen utama
/// (Hero Card Jatah Harian, Floating Capsule Nav Bar, dan Modal Bottom Sheet).
class FrostedSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color tintColor;
  final Color borderColor;
  final double blurSigma;

  const FrostedSurface({
    super.key,
    required this.child,
    required this.borderRadius,
    this.padding,
    required this.tintColor,
    required this.borderColor,
    this.blurSigma = 20,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: tintColor,
            borderRadius: borderRadius,
            border: Border.all(color: borderColor, width: 1),
          ),
          child: child,
        ),
      ),
    );
  }
}
