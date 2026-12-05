import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/firebase_env.dart';
import 'shared/providers/auth_providers.dart';
import 'shared/providers/preferences_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  // Firebase aktif hanya bila firebase.env.json dipasang saat build;
  // tanpa itu app berjalan di mode demo (data contoh lokal).
  var firebaseEnabled = false;
  final options = FirebaseEnv.currentPlatform;
  if (options != null) {
    try {
      await Firebase.initializeApp(options: options);
      firebaseEnabled = true;
    } on Object catch (e) {
      debugPrint('Firebase init gagal (${e.runtimeType}), pakai mode demo.');
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseEnabledProvider.overrideWithValue(firebaseEnabled),
      ],
      child: const AkarSakuApp(),
    ),
  );
}
