import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../i18n/app_text.dart';

/// Overlay animasi pembuka aplikasi AkarSaku (Opening App Animation).
///
/// Menampilkan emblem AkarSaku dengan animasi scale + fade (`Curves.easeOutCubic`),
/// lalu menghilang mulus ke layar utama. Set [enabled] = false di widget test.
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
  late final Animation<double> _scale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _overlayOpacity;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    if (!AppSplashOverlay.enabled) {
      _done = true;
      _ctrl = AnimationController(vsync: this);
      _scale = const AlwaysStoppedAnimation(1);
      _logoOpacity = const AlwaysStoppedAnimation(0);
      _overlayOpacity = const AlwaysStoppedAnimation(0);
      return;
    }

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
    _scale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
      ),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.40, curve: AppTokens.motionCurve),
      ),
    );
    _overlayOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.72, 1.0, curve: Curves.easeOutCubic),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppTokens.darkCanvas : AppTokens.lightCanvas;
    final textColor = isDark
        ? AppTokens.darkTextPrimary
        : AppTokens.lightTextPrimary;
    final mutedColor = isDark
        ? AppTokens.darkTextMuted
        : AppTokens.lightTextMuted;

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) => IgnorePointer(
              ignoring: _overlayOpacity.value < 0.05,
              child: Opacity(
                opacity: _overlayOpacity.value,
                child: ColoredBox(
                  color: bg,
                  child: Center(
                    child: Opacity(
                      opacity: _logoOpacity.value,
                      child: Transform.scale(
                        scale: _scale.value,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 92,
                              height: 92,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTokens.brandEmerald.withValues(
                                      alpha: 0.28,
                                    ),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.asset(
                                'assets/icon/akarsaku_icon.png',
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const ColoredBox(
                                  color: AppTokens.brandDeep,
                                  child: Icon(
                                    Icons.account_balance_wallet_rounded,
                                    color: Colors.white,
                                    size: 42,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'AkarSaku',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tahu. Atur. Tabung.',
                              style: TextStyle(
                                color: mutedColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
