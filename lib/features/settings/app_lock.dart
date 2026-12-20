import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../../shared/providers/preferences_provider.dart';
import '../../shared/i18n/app_text.dart';
import '../../core/theme/akar_icons.dart';

/// Aktif/nonaktif kunci biometrik (disimpan lokal).
final biometricLockEnabledProvider =
    NotifierProvider<BiometricLockEnabled, bool>(BiometricLockEnabled.new);

class BiometricLockEnabled extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(sharedPreferencesProvider).getBool(PrefKeys.biometricLock) ??
      false;

  /// Aktifkan hanya bila perangkat mendukung & user lolos autentikasi.
  Future<bool> enable(LocalAuthentication auth) async {
    final supported = await auth.isDeviceSupported();
    if (!supported) return false;
    final ok = await auth.authenticate(
      localizedReason: 'Konfirmasi untuk mengaktifkan kunci AkarSaku',
    );
    if (!ok) return false;
    state = true;
    await ref
        .read(sharedPreferencesProvider)
        .setBool(PrefKeys.biometricLock, true);
    return true;
  }

  Future<void> disable() async {
    state = false;
    await ref
        .read(sharedPreferencesProvider)
        .setBool(PrefKeys.biometricLock, false);
  }
}

final localAuthProvider = Provider<LocalAuthentication>(
  (_) => LocalAuthentication(),
);

/// Membungkus app: saat kembali dari background (dan kunci aktif), tampilkan
/// layar kunci biometrik + buramkan konten di app switcher.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _locked = false;
  bool _obscured = false;
  bool _authInProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locked = ref.read(biometricLockEnabledProvider);
    if (_locked) WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final enabled = ref.read(biometricLockEnabledProvider);
    if (!enabled || _authInProgress) return;
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        setState(() => _obscured = true); // blur di recent apps
      case AppLifecycleState.paused:
        setState(() => _locked = true);
      case AppLifecycleState.resumed:
        setState(() => _obscured = false);
        if (_locked) _unlock();
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _unlock() async {
    if (_authInProgress) return;
    _authInProgress = true;
    try {
      final ok = await ref
          .read(localAuthProvider)
          .authenticate(
            localizedReason: 'Buka AkarSaku',
            persistAcrossBackgrounding: true,
          );
      if (ok && mounted) setState(() => _locked = false);
    } on LocalAuthException {
      // Tetap terkunci; user bisa menekan tombol Buka.
    } finally {
      _authInProgress = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final showCover = _locked || _obscured;
    return Stack(
      children: [
        widget.child,
        if (showCover)
          Positioned.fill(
            child: ColoredBox(
              color: AppTokens.brandDeep,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      AkarIcons.lock,
                      color: Colors.white,
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'AkarSaku terkunci',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    if (_locked) ...[
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _unlock,
                        child: const Text('Buka'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
