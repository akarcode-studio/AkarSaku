import 'package:akarsaku/main.dart';
import 'package:akarsaku/core/theme/app_theme.dart';
import 'package:akarsaku/shared/providers/finance_providers.dart';
import 'package:akarsaku/shared/providers/preferences_provider.dart';
import 'package:akarsaku/shared/widgets/app_splash_overlay.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/demo_seed.dart';

final fixedNow = DateTime(2026, 12, 5, 10);

/// Pump app penuh pada ukuran layar tertentu (default 360×780 — lebar minimum).
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  Size size = const Size(360, 780),
  Map<String, Object> prefs = const {},
  List overrides = const [],
  bool seed = true,
}) async {
  AppTheme.useGoogleFonts = false;
  AppSplashOverlay.enabled = false;
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      clockProvider.overrideWithValue(() => fixedNow),
      if (seed) localSeedProvider.overrideWithValue(demoSeed(fixedNow)),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const AkarSakuApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Pump satu widget di dalam tema + ProviderScope.
Future<ProviderContainer> pumpWidgetWithTheme(
  WidgetTester tester,
  Widget child, {
  bool privacy = false,
  Size size = const Size(360, 780),
}) async {
  AppTheme.useGoogleFonts = false;
  AppSplashOverlay.enabled = false;
  SharedPreferences.setMockInitialValues({PrefKeys.privacyMode: privacy});
  final sp = await SharedPreferences.getInstance();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      clockProvider.overrideWithValue(() => fixedNow),
      localSeedProvider.overrideWithValue(demoSeed(fixedNow)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: child),
      ),
    ),
  );
  return container;
}
