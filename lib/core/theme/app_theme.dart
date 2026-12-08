import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

/// Tema "Clean Frosted Bento": Alabaster (light) & Obsidian (dark).
abstract final class AppTheme {
  /// Set `false` di test agar tidak mengambil font dari jaringan.
  static bool useGoogleFonts = true;

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final c = isDark ? AkarColors.dark : AkarColors.light;

    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppTokens.brandEmerald,
          brightness: brightness,
        ).copyWith(
          primary: AppTokens.brandEmerald,
          onPrimary: Colors.white,
          secondary: AppTokens.brandDeep,
          error: AppTokens.semanticRose,
          surface: c.bgCard,
          onSurface: c.textPrimary,
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bgCanvas,
      extensions: [c],
    );

    final textTheme = _applyFont(base.textTheme)
        .apply(bodyColor: c.textPrimary, displayColor: c.textPrimary);

    return base.copyWith(
      textTheme: textTheme,
      cardTheme: CardThemeData(
        color: c.bgCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusBento),
          side: BorderSide(color: c.borderSubtle),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: c.textPrimary,
        systemOverlayStyle: overlayStyleFor(brightness),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.bgCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
          borderSide: BorderSide(color: c.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
          borderSide: BorderSide(color: c.borderSubtle),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide(color: c.borderSubtle),
      ),
    );
  }

  static TextTheme _applyFont(TextTheme t) =>
      useGoogleFonts ? GoogleFonts.plusJakartaSansTextTheme(t) : t;

  /// Gaya status bar & navigation bar agar ikon selalu terbaca di Light/Dark.
  static SystemUiOverlayStyle overlayStyleFor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
    );
  }

  /// Gaya wajib untuk setiap nominal uang (tabular, letterSpacing -0.02em).
  static TextStyle money(TextStyle base) {
    final size = base.fontSize ?? 14;
    return base.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      letterSpacing: -0.02 * size,
    );
  }
}
