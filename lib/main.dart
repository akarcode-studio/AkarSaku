import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/firebase_env.dart';
import 'features/capture/import/category_guesser.dart';
import 'shared/providers/auth_providers.dart';
import 'shared/providers/preferences_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  CategoryGuesser.loadLearnedRules(prefs);

  // Config Firebase: (1) --dart-define-from-file=firebase.env.json, atau
  // (2) file native hasil `flutterfire configure` (google-services.json /
  // GoogleService-Info.plist). Tanpa keduanya app jalan di mode lokal.
  var firebaseEnabled = false;
  try {
    final options = FirebaseEnv.currentPlatform;
    await (options != null
        ? Firebase.initializeApp(options: options)
        : Firebase.initializeApp());
    firebaseEnabled = true;
  } on Object catch (e) {
    debugPrint('Firebase tidak aktif (${e.runtimeType}), pakai mode lokal.');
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
