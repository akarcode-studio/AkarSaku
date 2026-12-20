import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/widgets/ambient_background.dart';
import '../../core/widgets/floating_capsule_nav.dart';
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

class _AkarSakuShellState extends State<AkarSakuShell> {
  int _tabIndex = 0;
  int _prevIndex = 0;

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
        onGoToWallet: () => setState(() {
          _prevIndex = _tabIndex;
          _tabIndex = 1;
        }),
        onOpenOnboarding: () => _openModalSheet(OnboardingSheet(state: state)),
        onOpenCapture: (tab) =>
            _openModalSheet(CaptureSheet(state: state, initialTab: tab)),
      ),
      WalletScreen(state: state),
      CommitmentsScreen(state: state),
      InsightsScreen(state: state),
    ];

    final slideRight = _tabIndex >= _prevIndex;

    return Scaffold(
      backgroundColor: p.canvas,
      body: AnimatedScale(
        // iOS Scale-Back Effect saat modal sheet terbuka
        scale: state.isSheetOpen ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 280),
        curve: const Cubic(0.32, 0.72, 0, 1),
        child: AmbientBackground(
          ambient: state.ambient,
          isDark: state.isDark,
          child: Stack(
            children: [
              // Directional Shared-Axis Tab Transition (180ms)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  final offsetTween = Tween<Offset>(
                    begin: Offset(slideRight ? 0.04 : -0.04, 0),
                    end: Offset.zero,
                  );
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: offsetTween.animate(animation),
                      child: child,
                    ),
                  );
                },
                child: KeyedSubtree(
                  key: ValueKey(_tabIndex),
                  child: screens[_tabIndex],
                ),
              ),

              // Floating Capsule Navigation Bar
              Align(
                alignment: Alignment.bottomCenter,
                child: FloatingCapsuleNav(
                  currentIndex: _tabIndex,
                  palette: p,
                  isEnglish: state.language == 'EN',
                  onTabSelected: (idx) {
                    if (idx == _tabIndex) return;
                    setState(() {
                      _prevIndex = _tabIndex;
                      _tabIndex = idx;
                    });
                  },
                  onFabTap: () => _openCaptureMenu(state),
                  onFabLongPress: () => _openCaptureMenu(state),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
