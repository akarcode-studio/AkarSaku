import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'preferences_provider.dart';

/// Privacy Mode global (SECURITY.md §3). Saat `true`, seluruh nominal di UI
/// dan teks notifikasi lokal wajib disamarkan.
final privacyModeProvider = NotifierProvider<PrivacyModeNotifier, bool>(
  PrivacyModeNotifier.new,
);

class PrivacyModeNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(sharedPreferencesProvider).getBool(PrefKeys.privacyMode) ??
      false;

  void toggle() => set(!state);

  void set(bool value) {
    state = value;
    ref.read(sharedPreferencesProvider).setBool(PrefKeys.privacyMode, value);
  }
}
