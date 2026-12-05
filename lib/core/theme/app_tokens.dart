import 'package:material_ui/material_ui.dart';

/// Design tokens "Clean Frosted Bento" (lihat DESIGN.md §2 & §4).
abstract final class AppTokens {
  // ── Warna dasar ─────────────────────────────────────────────
  static const Color lightCanvas = Color(0xFFF6F7F9); // Alabaster
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color darkCanvas = Color(0xFF0B0C0E); // Obsidian
  static const Color darkCard = Color(0xFF14161A);

  static const Color lightBorder = Color(0x140F172A); // rgba(15,23,42,0.08)
  static const Color darkBorder = Color(0x17FFFFFF); // rgba(255,255,255,0.09)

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

  // ── Motion ──────────────────────────────────────────────────
  static const Curve motionCurve = Curves.easeOutCubic;
  static const Duration motionFast = Duration(milliseconds: 320);
  static const Duration motionSlow = Duration(milliseconds: 400);
}

/// Token yang bergantung pada brightness, diakses via `context.tokens`.
@immutable
class AkarColors extends ThemeExtension<AkarColors> {
  const AkarColors({
    required this.bgCanvas,
    required this.bgCard,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textMuted,
  });

  final Color bgCanvas;
  final Color bgCard;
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
    borderSubtle: AppTokens.lightBorder,
    textPrimary: AppTokens.lightTextPrimary,
    textMuted: AppTokens.lightTextMuted,
  );

  static const dark = AkarColors(
    bgCanvas: AppTokens.darkCanvas,
    bgCard: AppTokens.darkCard,
    borderSubtle: AppTokens.darkBorder,
    textPrimary: AppTokens.darkTextPrimary,
    textMuted: AppTokens.darkTextMuted,
  );

  @override
  AkarColors copyWith({
    Color? bgCanvas,
    Color? bgCard,
    Color? borderSubtle,
    Color? textPrimary,
    Color? textMuted,
  }) =>
      AkarColors(
        bgCanvas: bgCanvas ?? this.bgCanvas,
        bgCard: bgCard ?? this.bgCard,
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
