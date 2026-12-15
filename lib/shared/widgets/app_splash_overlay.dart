import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../i18n/app_text.dart';

/// Overlay animasi pembuka aplikasi AkarSaku (Opening App Animation).
///
/// Menampilkan ambient glow Deep Emerald, ring denyut halus, emblem AkarSaku,
/// wordmark berjenjang, indikator progres tipis, dan signature studio di bawah,
/// lalu menghilang mulus (`Curves.easeOutCubic`) ke layar utama.
///
/// Dibungkus `Material` agar seluruh `Text` mewarisi tema tipografi aplikasi
/// (bebas garis bawah kuning debug Flutter). Set [enabled] = false di widget test.
class AppSplashOverlay extends StatefulWidget {
  const AppSplashOverlay({super.key, required this.child});

  /// Nonaktifkan di widget test agar test tidak menunggu timer animasi.
  static bool enabled = true;

  final Widget child;

  @override
  State<AppSplashOverlay> createState() => _AppSplashOverlayState();
}

class _AppSplashOverlayState extends State<AppSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _iconScale;
  late final Animation<double> _iconOpacity;
  late final Animation<double> _ringProgress;
  late final Animation<double> _titleOpacity;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineOpacity;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _barProgress;
  late final Animation<double> _overlayOpacity;
  late final Animation<double> _overlayExitScale;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    if (!AppSplashOverlay.enabled) {
      _done = true;
      _ctrl = AnimationController(vsync: this);
      _iconScale = const AlwaysStoppedAnimation(1);
      _iconOpacity = const AlwaysStoppedAnimation(0);
      _ringProgress = const AlwaysStoppedAnimation(1);
      _titleOpacity = const AlwaysStoppedAnimation(0);
      _titleSlide = const AlwaysStoppedAnimation(Offset.zero);
      _taglineOpacity = const AlwaysStoppedAnimation(0);
      _taglineSlide = const AlwaysStoppedAnimation(Offset.zero);
      _barProgress = const AlwaysStoppedAnimation(1);
      _overlayOpacity = const AlwaysStoppedAnimation(0);
      _overlayExitScale = const AlwaysStoppedAnimation(1);
      return;
    }

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1550),
    );
    _iconScale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.42, curve: Curves.easeOutBack),
      ),
    );
    _iconOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.28, curve: Curves.easeOutCubic),
      ),
    );
    _ringProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.08, 0.65, curve: Curves.easeOutCubic),
      ),
    );
    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.18, 0.46, curve: Curves.easeOutCubic),
      ),
    );
    _titleSlide = Tween<Offset>(begin: const Offset(0, 12), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _ctrl,
            curve: const Interval(0.18, 0.48, curve: Curves.easeOutCubic),
          ),
        );
    _taglineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.30, 0.58, curve: Curves.easeOutCubic),
      ),
    );
    _taglineSlide = Tween<Offset>(begin: const Offset(0, 8), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _ctrl,
            curve: const Interval(0.30, 0.58, curve: Curves.easeOutCubic),
          ),
        );
    _barProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.22, 0.76, curve: Curves.easeInOutCubic),
      ),
    );
    _overlayOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.76, 1.0, curve: Curves.easeOutCubic),
      ),
    );
    _overlayExitScale = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.76, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _done = true);
      }
    });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = theme.colorScheme.primary;
    final bg = isDark ? AppTokens.darkCanvas : AppTokens.lightCanvas;
    final textColor = isDark
        ? AppTokens.darkTextPrimary
        : AppTokens.lightTextPrimary;
    final mutedColor = isDark
        ? AppTokens.darkTextMuted
        : AppTokens.lightTextMuted;
    final baseStyle = theme.textTheme.bodyMedium ?? const TextStyle();

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.overlayStyleFor(theme.brightness),
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final ringAlpha = ((1.0 - _ringProgress.value) * 0.42).clamp(
                  0.0,
                  1.0,
                );
                final ringSize = 96.0 + (_ringProgress.value * 76.0);
                final glowAlpha = isDark ? 0.22 : 0.14;

                return IgnorePointer(
                  ignoring: _overlayOpacity.value < 0.05,
                  child: Opacity(
                    opacity: _overlayOpacity.value,
                    child: Material(
                      color: bg,
                      child: Transform.scale(
                        scale: _overlayExitScale.value,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // Ambient Deep Emerald radial glow (ringan 120Hz).
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: const Alignment(0, -0.08),
                                  radius: 0.72 + (_ringProgress.value * 0.12),
                                  colors: [
                                    accent.withValues(
                                      alpha: glowAlpha * _iconOpacity.value,
                                    ),
                                    AppTokens.brandDeep.withValues(
                                      alpha:
                                          (isDark ? 0.14 : 0.05) *
                                          _iconOpacity.value,
                                    ),
                                    bg.withValues(alpha: 0),
                                  ],
                                  stops: const [0.0, 0.45, 1.0],
                                ),
                              ),
                            ),

                            // Konten utama tengah.
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 176,
                                    height: 120,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        // Pulse ring tunggal halus.
                                        if (ringAlpha > 0.01)
                                          Container(
                                            width: ringSize,
                                            height: ringSize,
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    26 +
                                                        _ringProgress.value *
                                                            16,
                                                  ),
                                              border: Border.all(
                                                color: accent.withValues(
                                                  alpha: ringAlpha,
                                                ),
                                                width: 1.4,
                                              ),
                                            ),
                                          ),
                                        // Emblem AkarSaku.
                                        Opacity(
                                          opacity: _iconOpacity.value,
                                          child: Transform.scale(
                                            scale: _iconScale.value,
                                            child: Container(
                                              width: 96,
                                              height: 96,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(26),
                                                border: Border.all(
                                                  color: accent.withValues(
                                                    alpha: isDark ? 0.35 : 0.22,
                                                  ),
                                                  width: 1,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: accent.withValues(
                                                      alpha: isDark
                                                          ? 0.34
                                                          : 0.22,
                                                    ),
                                                    blurRadius: 32,
                                                    spreadRadius: -4,
                                                    offset: const Offset(0, 14),
                                                  ),
                                                ],
                                              ),
                                              clipBehavior: Clip.antiAlias,
                                              child: Image.asset(
                                                'assets/icon/akarsaku_icon.png',
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, _, _) =>
                                                    const ColoredBox(
                                                      color:
                                                          AppTokens.brandDeep,
                                                      child: Icon(
                                                        Icons
                                                            .account_balance_wallet_rounded,
                                                        color: Colors.white,
                                                        size: 44,
                                                      ),
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // Wordmark AkarSaku (Akar + Emerald Saku).
                                  Opacity(
                                    opacity: _titleOpacity.value,
                                    child: Transform.translate(
                                      offset: _titleSlide.value,
                                      child: RichText(
                                        text: TextSpan(
                                          style: baseStyle.copyWith(
                                            fontSize: 28,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.7,
                                            decoration: TextDecoration.none,
                                          ),
                                          children: [
                                            TextSpan(
                                              text: 'Akar',
                                              style: TextStyle(
                                                color: textColor,
                                              ),
                                            ),
                                            TextSpan(
                                              text: 'Saku',
                                              style: TextStyle(color: accent),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),

                                  // Tagline dalam kapsul halus.
                                  Opacity(
                                    opacity: _taglineOpacity.value,
                                    child: Transform.translate(
                                      offset: _taglineSlide.value,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              (isDark
                                                      ? Colors.white
                                                      : AppTokens.brandDeep)
                                                  .withValues(alpha: 0.06),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color:
                                                (isDark
                                                        ? Colors.white
                                                        : AppTokens.brandDeep)
                                                    .withValues(alpha: 0.08),
                                          ),
                                        ),
                                        child: Text(
                                          'Tahu. Atur. Tabung.',
                                          style: baseStyle.copyWith(
                                            color: mutedColor,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.9,
                                            decoration: TextDecoration.none,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 28),

                                  // Indikator progres tipis.
                                  Opacity(
                                    opacity: _taglineOpacity.value,
                                    child: Container(
                                      width: 84,
                                      height: 3,
                                      decoration: BoxDecoration(
                                        color: mutedColor.withValues(
                                          alpha: 0.16,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      alignment: Alignment.centerLeft,
                                      child: FractionallySizedBox(
                                        widthFactor: _barProgress.value.clamp(
                                          0.0,
                                          1.0,
                                        ),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                AppTokens.brandDeep,
                                                accent,
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Footer studio signature.
                            SafeArea(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 20),
                                  child: Opacity(
                                    opacity: _taglineOpacity.value * 0.65,
                                    child: Text(
                                      'by Akarcode Studio',
                                      style: baseStyle.copyWith(
                                        color: mutedColor,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.6,
                                        decoration: TextDecoration.none,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
