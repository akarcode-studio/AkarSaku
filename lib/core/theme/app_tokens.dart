import 'package:material_ui/material_ui.dart';

/// Design tokens "Clean Frosted Bento" (lihat DESIGN.md §2 & §4).
abstract final class AppTokens {
  // ── Warna dasar (Clean Frosted Bento v1.6.0) ────────────────
  static const Color lightCanvas = Color(0xFFF6F8F7); // Alabaster
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightNested = Color(0xFFF1F5F9);
  static const Color darkCanvas = Color(0xFF080D0B); // Obsidian Tonal
  static const Color darkCard = Color(0xFF111916);
  static const Color darkNested = Color(0xFF1A2420);

  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color darkBorder = Color(0x0FFFFFFF); // rgba(255,255,255,0.06)

  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextMuted = Color(0xFF64748B);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  // ── Brand & semantik ────────────────────────────────────────
  static const Color brandEmerald = Color(0xFF10B981);
  static const Color brandDeep = Color(0xFF0B3C2D);
  static const Color semanticAmber = Color(0xFFF59E0B);
  static const Color semanticRose = Color(0xFFF43F5E);

  // ── Radius ──────────────────────────────────────────────────
  static const double radiusHero = 26;
  static const double radiusBento = 22;
  static const double radiusSmall = 16;
  static const double radiusPill = 999;

  // ── Spacing (grid 4px) ──────────────────────────────────────
  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space6 = 24;
  static const double screenPadding = 16;
  static const double bentoGap = 12;

  // ── Efek ────────────────────────────────────────────────────
  /// Sigma blur BackdropFilter — HANYA untuk Hero, Nav Bar, Bottom Sheet.
  static const double frostedBlur = 20;

  // ── Motion (60/120fps GPU-composited) ───────────────────────
  static const Curve motionCurve = Curves.easeOutCubic;
  static const Curve motionIos = Cubic(0.32, 0.72, 0.0, 1.0);
  static const Curve motionTab = Cubic(0.22, 1.0, 0.36, 1.0);
  static const Duration motionFast = Duration(milliseconds: 280);
  static const Duration motionSlow = Duration(milliseconds: 420);
}

/// Token yang bergantung pada brightness, diakses via `context.tokens`.
@immutable
class AkarColors extends ThemeExtension<AkarColors> {
  const AkarColors({
    required this.bgCanvas,
    required this.bgCard,
    required this.bgNested,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textMuted,
  });

  final Color bgCanvas;
  final Color bgCard;
  final Color bgNested;
  final Color borderSubtle;
  final Color textPrimary;
  final Color textMuted;

  Color get emerald => AppTokens.brandEmerald;
  Color get deep => AppTokens.brandDeep;
  Color get amber => AppTokens.semanticAmber;
  Color get rose => AppTokens.semanticRose;

  static const light = AkarColors(
    bgCanvas: AppTokens.lightCanvas,
    bgCard: AppTokens.lightCard,
    bgNested: AppTokens.lightNested,
    borderSubtle: AppTokens.lightBorder,
    textPrimary: AppTokens.lightTextPrimary,
    textMuted: AppTokens.lightTextMuted,
  );

  static const dark = AkarColors(
    bgCanvas: AppTokens.darkCanvas,
    bgCard: AppTokens.darkCard,
    bgNested: AppTokens.darkNested,
    borderSubtle: AppTokens.darkBorder,
    textPrimary: AppTokens.darkTextPrimary,
    textMuted: AppTokens.darkTextMuted,
  );

  @override
  AkarColors copyWith({
    Color? bgCanvas,
    Color? bgCard,
    Color? bgNested,
    Color? borderSubtle,
    Color? textPrimary,
    Color? textMuted,
  }) => AkarColors(
    bgCanvas: bgCanvas ?? this.bgCanvas,
    bgCard: bgCard ?? this.bgCard,
    bgNested: bgNested ?? this.bgNested,
    borderSubtle: borderSubtle ?? this.borderSubtle,
    textPrimary: textPrimary ?? this.textPrimary,
    textMuted: textMuted ?? this.textMuted,
  );

  @override
  AkarColors lerp(AkarColors? other, double t) {
    if (other == null) return this;
    return AkarColors(
      bgCanvas: Color.lerp(bgCanvas, other.bgCanvas, t)!,
      bgCard: Color.lerp(bgCard, other.bgCard, t)!,
      bgNested: Color.lerp(bgNested, other.bgNested, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
    );
  }
}

extension AkarThemeX on BuildContext {
  AkarColors get tokens =>
      Theme.of(this).extension<AkarColors>() ?? AkarColors.light;
}
