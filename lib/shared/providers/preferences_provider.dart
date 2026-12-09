import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/ambient_backdrop.dart';

/// Di-override di `main()` dengan instance yang sudah di-load.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('override sharedPreferencesProvider di main()'),
);

abstract final class PrefKeys {
  static const privacyMode = 'privacy_mode';
  static const themeMode = 'theme_mode';
  static const ambientPreset = 'ambient_preset';
  static const biometricLock = 'biometric_lock';
  static const fxRatesCache = 'fx_rates_cache';
  static const fxRatesUpdatedAt = 'fx_rates_updated_at';
  static const fxManualRates = 'fx_manual_rates';
  static const profileAvatarPath = 'profile_avatar_path';
  static const profileAvatarTheme = 'profile_avatar_theme';
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final v = ref
        .watch(sharedPreferencesProvider)
        .getString(PrefKeys.themeMode);
    return ThemeMode.values.firstWhere(
      (m) => m.name == v,
      orElse: () => ThemeMode.system,
    );
  }

  void set(ThemeMode mode) {
    state = mode;
    ref
        .read(sharedPreferencesProvider)
        .setString(PrefKeys.themeMode, mode.name);
  }
}

final ambientPresetProvider =
    NotifierProvider<AmbientPresetNotifier, AmbientPreset>(
      AmbientPresetNotifier.new,
    );

class AmbientPresetNotifier extends Notifier<AmbientPreset> {
  @override
  AmbientPreset build() => AmbientPreset.fromName(
    ref.watch(sharedPreferencesProvider).getString(PrefKeys.ambientPreset),
  );

  void set(AmbientPreset preset) {
    state = preset;
    ref
        .read(sharedPreferencesProvider)
        .setString(PrefKeys.ambientPreset, preset.name);
  }
}
