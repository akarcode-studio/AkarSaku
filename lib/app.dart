import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/settings/app_lock.dart';
import 'router/app_router.dart';
import 'shared/i18n/app_text.dart';
import 'shared/providers/customization_provider.dart';
import 'shared/providers/preferences_provider.dart';
import 'shared/services/app_data_sync_service.dart';
import 'shared/services/home_widget_sync_service.dart';
import 'shared/services/settings_sync_service.dart';
import 'shared/widgets/app_splash_overlay.dart';

class AkarSakuApp extends ConsumerWidget {
  const AkarSakuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(homeWidgetAutoSyncProvider);
    ref.watch(settingsSyncProvider);
    ref.watch(appDataSyncProvider);
    final custom = ref.watch(customizationProvider);
    final compact = custom.density == CardDensity.compact;
    return MaterialApp.router(
      title: 'AkarSaku',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(accent: custom.accent, compact: compact),
      darkTheme: AppTheme.dark(accent: custom.accent, compact: compact),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => AppLocaleScope(
        locale: custom.locale,
        child: AppSplashOverlay(
          child: AppLockGate(child: child ?? const SizedBox()),
        ),
      ),
    );
  }
}
