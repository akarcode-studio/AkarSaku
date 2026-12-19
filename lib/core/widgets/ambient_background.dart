import 'package:material_ui/material_ui.dart';

import '../theme/akarsaku_theme.dart';

class AmbientBackground extends StatelessWidget {
  final AkarAmbient ambient;
  final bool isDark;
  final Widget child;

  const AmbientBackground({
    super.key,
    required this.ambient,
    required this.isDark,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = isDark
        ? const Color(0xFF090E0C)
        : const Color(0xFFF8FAFC);

    List<Widget> blobs = [];
    if (ambient != AkarAmbient.minimal) {
      Color primaryBlob;
      Color secondaryBlob;

      switch (ambient) {
        case AkarAmbient.aurora:
          primaryBlob = const Color(0xFF10B981);
          secondaryBlob = const Color(0xFF20D4BF);
          break;
        case AkarAmbient.midnight:
          primaryBlob = const Color(0xFF3B82F6);
          secondaryBlob = const Color(0xFF6366F1);
          break;
        case AkarAmbient.sunset:
          primaryBlob = const Color(0xFFF59E0B);
          secondaryBlob = const Color(0xFFEC4899);
          break;
        case AkarAmbient.minimal:
          primaryBlob = Colors.transparent;
          secondaryBlob = Colors.transparent;
          break;
      }

      final alphaTop = isDark ? 0.16 : 0.10;
      final alphaBot = isDark ? 0.10 : 0.07;

      blobs = [
        Positioned(
          top: -90,
          left: -60,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  primaryBlob.withValues(alpha: alphaTop),
                  primaryBlob.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 120,
          right: -80,
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  secondaryBlob.withValues(alpha: alphaBot),
                  secondaryBlob.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      color: baseColor,
      child: Stack(fit: StackFit.expand, children: [...blobs, child]),
    );
  }
}
