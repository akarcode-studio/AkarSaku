import 'package:cupertino_ui/cupertino_ui.dart' hide Text;
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/widgets/ambient_background.dart';
import '../../core/widgets/floating_capsule_nav.dart';
import '../../shared/i18n/app_text.dart';
import '../home/home_screen.dart';
import '../wallet/wallet_screen.dart';
import '../commitments/commitments_screen.dart';
import '../insights/insights_screen.dart';
import '../capture/capture_sheet.dart';
import '../home/transactions_screen.dart';
import '../onboarding/onboarding_sheet.dart';
import '../profile/profile_settings_screen.dart';

class AkarSakuShell extends StatefulWidget {
  final AkarSakuUiState state;

  const AkarSakuShell({super.key, required this.state});

  @override
  State<AkarSakuShell> createState() => _AkarSakuShellState();
}

class _AkarSakuShellState extends State<AkarSakuShell>
    with SingleTickerProviderStateMixin {
  int _tabIndex = 0;
  int _prevIndex = 0;
  late final AnimationController _tabAnim;
  late final Animation<double> _curved;

  @override
  void initState() {
    super.initState();
    _tabAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      value: 1.0,
    );
    _curved = CurvedAnimation(parent: _tabAnim, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _tabAnim.dispose();
    super.dispose();
  }

  void _switchTab(int idx) {
    if (idx == _tabIndex) return;
    setState(() {
      _prevIndex = _tabIndex;
      _tabIndex = idx;
    });
    _tabAnim.forward(from: 0.0);
  }

  Future<void> _openModalSheet(Widget sheet) async {
    widget.state.setSheetOpen(true);
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet,
    );
    widget.state.setSheetOpen(false);
  }

  Future<void> _openCaptureMenu(AkarSakuUiState state) async {
    final tab = await showModalBottomSheet<int>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.edit_note_rounded),
              title: const Text('Input Manual'),
              onTap: () => Navigator.pop(ctx, 0),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_rounded),
              title: const Text('Impor Mutasi PDF'),
              onTap: () => Navigator.pop(ctx, 1),
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_rounded),
              title: const Text('Foto Struk'),
              onTap: () => Navigator.pop(ctx, 2),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (tab != null && mounted) {
      await _openModalSheet(CaptureSheet(state: state, initialTab: tab));
    }
  }

  void _openProfile() {
    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (_) => ProfileSettingsScreen(state: widget.state),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final p = state.palette;

    final screens = [
      HomeScreen(
        state: state,
        onOpenProfile: _openProfile,
        onOpenSearch: () => Navigator.push(
          context,
          CupertinoPageRoute(builder: (_) => TransactionsScreen(state: state)),
        ),
        onGoToWallet: () => _switchTab(1),
        onOpenOnboarding: () => _openModalSheet(OnboardingSheet(state: state)),
        onOpenCapture: (tab) =>
            _openModalSheet(CaptureSheet(state: state, initialTab: tab)),
      ),
      WalletScreen(state: state),
      CommitmentsScreen(state: state),
      InsightsScreen(state: state),
    ];

    final slideDir = _tabIndex >= _prevIndex ? 1.0 : -1.0;

    return Scaffold(
      backgroundColor: p.canvas,
      body: AnimatedScale(
        // iOS Scale-Back Effect saat modal sheet terbuka
        scale: state.isSheetOpen ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        child: AmbientBackground(
          ambient: state.ambient,
          isDark: state.isDark,
          child: Stack(
            children: [
              // Kept-alive tabs: tidak destroy/rebuild saat pindah tab (0 frame-drop)
              for (var i = 0; i < screens.length; i++)
                _KeptAliveTab(
                  active: i == _tabIndex,
                  animation: _curved,
                  slideDir: slideDir,
                  child: screens[i],
                ),

              // Floating Capsule Navigation Bar
              Align(
                alignment: Alignment.bottomCenter,
                child: RepaintBoundary(
                  child: FloatingCapsuleNav(
                    currentIndex: _tabIndex,
                    palette: p,
                    isEnglish: state.language == 'EN',
                    onTabSelected: _switchTab,
                    onFabTap: () => _openCaptureMenu(state),
                    onFabLongPress: () => _openCaptureMenu(state),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeptAliveTab extends StatelessWidget {
  final bool active;
  final Animation<double> animation;
  final double slideDir;
  final Widget child;

  const _KeptAliveTab({
    required this.active,
    required this.animation,
    required this.slideDir,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Offstage(
      offstage: !active,
      child: TickerMode(
        enabled: active,
        child: IgnorePointer(
          ignoring: !active,
          child: RepaintBoundary(
            child: active
                ? AnimatedBuilder(
                    animation: animation,
                    builder: (context, c) {
                      final t = animation.value;
                      if (t >= 1.0) return c!;
                      return Opacity(
                        opacity: t,
                        child: Transform.translate(
                          offset: Offset((1.0 - t) * 14.0 * slideDir, 0),
                          child: c,
                        ),
                      );
                    },
                    child: child,
                  )
                : child,
          ),
        ),
      ),
    );
  }
}
