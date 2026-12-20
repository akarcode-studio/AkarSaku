import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'app_tokens.dart';

/// 4 preset tampilan siap pakai yang mengatur canvas/card/hero + aksen.
enum AkarThemePreset {
  linenEmerald(
    'Linen Emerald',
    'Terang & hangat',
    Color(0xFFF5F0E8), // canvas
    Color(0xFFFFFFFF), // card
    Color(0xFF10B981), // accent
    false,
  ),
  obsidian(
    'Obsidian',
    'Gelap elegan',
    Color(0xFF0D0F0E), // canvas
    Color(0xFF161A18), // card
    Color(0xFF10B981), // accent
    true,
  ),
  softSage(
    'Soft Sage',
    'Hijau lembut',
    Color(0xFFF0F4F0), // canvas
    Color(0xFFFFFFFF), // card
    Color(0xFF4ADE80), // accent
    false,
  ),
  warmSand(
    'Warm Sand',
    'Pasir hangat',
    Color(0xFFFAF7F0), // canvas
    Color(0xFFFFF8F0), // card
    Color(0xFFF59E0B), // accent
    false,
  );

  final String label;
  final String description;
  final Color canvas;
  final Color card;
  final Color accent;
  final bool isDark;

  const AkarThemePreset(
    this.label,
    this.description,
    this.canvas,
    this.card,
    this.accent,
    this.isDark,
  );
}

enum AkarAccent {
  emerald('Emerald', Color(0xFF10B981), Color(0xFF0B3C2D)),
  mint('Mint Teal', Color(0xFF20D4BF), Color(0xFF0F766E)),
  indigo('Indigo', Color(0xFF6366F1), Color(0xFF4338CA)),
  sky('Ocean Sky', Color(0xFF0EA5E9), Color(0xFF0369A1)),
  violet('Royal Violet', Color(0xFF8B5CF6), Color(0xFF6D28D9));

  final String label;
  final Color darkAccent;
  final Color lightAccent;
  const AkarAccent(this.label, this.darkAccent, this.lightAccent);
}

enum AkarAmbient {
  minimal('Minimal'),
  aurora('Aurora'),
  midnight('Midnight'),
  sunset('Sunset');

  final String label;
  const AkarAmbient(this.label);
}

enum AkarDensity {
  comfortable('Nyaman', 16.0, 14.0),
  compact('Ringkas', 12.0, 10.0);

  final String label;
  final double cardPadding;
  final double sectionGap;
  const AkarDensity(this.label, this.cardPadding, this.sectionGap);
}

/// Warna semantik DIKUNCI permanen agar tidak pernah bentrok dengan 5 warna aksen user.
class AkarSemanticColors {
  static const Color safe = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color deepEmerald = Color(0xFF0B3C2D);
  static const Color deepEmeraldDark = Color(0xFF062219);
}

class AkarPalette {
  final bool isDark;
  final AkarAccent accentOption;
  final AkarDensity density;
  final AkarThemePreset? preset;

  const AkarPalette({
    required this.isDark,
    required this.accentOption,
    required this.density,
    this.preset,
  });

  Color get canvas =>
      preset?.canvas ??
      (isDark ? const Color(0xFF090E0C) : const Color(0xFFF8FAFC));
  Color get card =>
      preset?.card ??
      (isDark ? const Color(0xFF121A17) : const Color(0xFFFFFFFF));
  Color get cardElevated =>
      isDark ? const Color(0xFF192420) : const Color(0xFFF1F5F9);
  Color get border =>
      isDark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFE2E8F0);
  Color get textPrimary =>
      isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  Color get textSecondary =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
  Color get textMuted =>
      isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);

  Color get accent =>
      isDark ? accentOption.darkAccent : accentOption.lightAccent;
  Color get onAccent => isDark && accentOption == AkarAccent.mint
      ? const Color(0xFF062219)
      : Colors.white;
}

class AkarSakuTheme {
  static ThemeData build({required bool isDark, required AkarAccent accent}) {
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final primary = isDark ? accent.darkAccent : accent.lightAccent;
    final scaffoldBg = isDark
        ? const Color(0xFF090E0C)
        : const Color(0xFFF8FAFC);

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: scaffoldBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: brightness,
        primary: primary,
        surface: isDark ? const Color(0xFF121A17) : Colors.white,
      ),
      splashFactory: InkSparkle.splashFactory,
      extensions: [isDark ? AkarColors.dark : AkarColors.light],
    );
    return base.copyWith(
      textTheme: AppTheme.useGoogleFonts
          ? GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
          : base.textTheme,
    );
  }
}
