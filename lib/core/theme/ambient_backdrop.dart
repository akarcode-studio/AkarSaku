import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// 4 preset latar ambien halus (DESIGN.md §2).
enum AmbientPreset {
  minimal('Minimal'),
  aurora('Aurora'),
  midnight('Midnight'),
  forest('Forest');

  const AmbientPreset(this.label);
  final String label;

  static AmbientPreset fromName(String? name) => AmbientPreset.values
      .firstWhere((p) => p.name == name, orElse: () => AmbientPreset.minimal);

  /// Dua warna glow radial (null untuk Minimal).
  List<Color>? get glowColors => switch (this) {
        AmbientPreset.minimal => null,
        AmbientPreset.aurora => const [AppTokens.brandEmerald, Color(0xFF0EA5E9)],
        AmbientPreset.midnight => const [Color(0xFF6366F1), Color(0xFF06B6D4)],
        AmbientPreset.forest => const [AppTokens.brandDeep, Color(0xFF14B8A6)],
      };
}

/// Latar layar: canvas polos + 2 radial glow (opacity 12–18%).
/// Murni gradient — tanpa BackdropFilter, jadi ringan di 60/120Hz.
class AmbientBackdrop extends StatelessWidget {
  const AmbientBackdrop({super.key, required this.preset, required this.child});

  final AmbientPreset preset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final canvas = context.tokens.bgCanvas;
    final glows = preset.glowColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final alpha = isDark ? 0.18 : 0.12;

    return DecoratedBox(
      decoration: BoxDecoration(color: canvas),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (glows != null) ...[
            _Glow(
              alignment: const Alignment(-1.1, -1.0),
              color: glows[0].withValues(alpha: alpha),
            ),
            _Glow(
              alignment: const Alignment(1.2, -0.2),
              color: glows[1].withValues(alpha: alpha),
            ),
          ],
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.alignment, required this.color});
  final Alignment alignment;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: alignment,
              radius: 1.0,
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      );
}
