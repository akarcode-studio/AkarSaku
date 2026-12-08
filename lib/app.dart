import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/settings/app_lock.dart';
import 'router/app_router.dart';
import 'shared/providers/preferences_provider.dart';
import 'shared/widgets/app_splash_overlay.dart';

class AkarSakuApp extends ConsumerWidget {
  const AkarSakuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'AkarSaku',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => AppSplashOverlay(
        child: AppLockGate(child: child ?? const SizedBox()),
      ),
    );
  }
}
