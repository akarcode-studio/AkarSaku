import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/firebase_env.dart';
import 'core/theme/app_tokens.dart';
import 'features/capture/import/category_guesser.dart';
import 'shared/providers/auth_providers.dart';
import 'shared/providers/preferences_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  CategoryGuesser.loadLearnedRules(prefs);

  // AkarSaku 100% berbasis cloud database & login (tidak ada mode lokal
  // tanpa akun). Konfigurasi dibaca dari --dart-define-from-file atau file
  // native google-services.json / GoogleService-Info.plist.
  var firebaseEnabled = false;
  try {
    final options = FirebaseEnv.currentPlatform;
    await (options != null
        ? Firebase.initializeApp(options: options)
        : Firebase.initializeApp());
    firebaseEnabled = true;
  } on Object catch (e) {
    debugPrint('Firebase gagal diinisialisasi (${e.runtimeType}).');
  }

  if (!firebaseEnabled) {
    runApp(const _CloudRequiredApp());
    return;
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseEnabledProvider.overrideWithValue(true),
      ],
      child: const AkarSakuApp(),
    ),
  );
}

/// Layar pengaman bila build kehilangan konfigurasi Firebase — memastikan
/// aplikasi tidak pernah berjalan dalam mode lokal tanpa login/sinkronisasi.
class _CloudRequiredApp extends StatelessWidget {
  const _CloudRequiredApp();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    home: const Scaffold(
      backgroundColor: AppTokens.darkCanvas,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 56,
                  color: AppTokens.brandEmerald,
                ),
                SizedBox(height: 16),
                Text(
                  'Koneksi Database Diperlukan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTokens.darkTextPrimary,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'AkarSaku memerlukan akun & koneksi cloud database agar data selalu tersinkron antar perangkat. Pastikan konfigurasi Firebase terpasang lalu buka ulang aplikasi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTokens.darkTextMuted, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
