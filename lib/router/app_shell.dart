import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/ambient_backdrop.dart';
import '../features/capture/capture_bottom_sheet.dart';
import '../shared/providers/customization_provider.dart';
import '../shared/providers/preferences_provider.dart';
import '../shared/widgets/floating_capsule_nav_bar.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void openRequested() => WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted || !ref.read(captureRequestProvider)) return;
      ref.read(captureRequestProvider.notifier).clear();
      CaptureBottomSheet.show(context);
    });
    if (ref.read(captureRequestProvider)) openRequested();
    ref.listen(captureRequestProvider, (_, pending) {
      if (pending) openRequested();
    });
    return AmbientBackdrop(
      preset: ref.watch(ambientPresetProvider),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: shell,
        bottomNavigationBar: FloatingCapsuleNavBar(
          items: FloatingCapsuleNavBar.itemsFor(
            ref.watch(customizationProvider.select((c) => c.locale)),
          ),
          currentIndex: shell.currentIndex,
          onTap: (i) =>
              shell.goBranch(i, initialLocation: i == shell.currentIndex),
          onCenterTap: () => CaptureBottomSheet.show(context),
        ),
      ),
    );
  }
}
