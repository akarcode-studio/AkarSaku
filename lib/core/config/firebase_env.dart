import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Konfigurasi Firebase dibaca dari `--dart-define-from-file=firebase.env.json`
/// (file lokal, di-.gitignore). Tidak ada kredensial di repo publik.
///
/// Buat file env dari hasil `flutterfire configure`:
/// `dart run tool/firebase_env_from_options.dart`
abstract final class FirebaseEnv {
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );
  static const androidApiKey = String.fromEnvironment(
    'FIREBASE_ANDROID_API_KEY',
  );
  static const androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const iosApiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');
  static const webClientId = String.fromEnvironment('FIREBASE_WEB_CLIENT_ID');

  /// Database Firestore khusus AkarSaku (named database), supaya tidak
  /// bercampur dengan app lain di project Firebase yang sama.
  static const firestoreDatabase = String.fromEnvironment(
    'FIREBASE_FIRESTORE_DATABASE',
    defaultValue: 'akarsaku',
  );

  /// Opsi untuk platform saat ini, atau `null` bila belum dikonfigurasi
  /// (dicoba config native, lalu mode lokal).
  static FirebaseOptions? get currentPlatform {
    if (projectId.isEmpty || kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android when androidAppId.isNotEmpty => FirebaseOptions(
        apiKey: androidApiKey,
        appId: androidAppId,
        messagingSenderId: messagingSenderId,
        projectId: projectId,
        storageBucket: storageBucket.isEmpty ? null : storageBucket,
      ),
      TargetPlatform.iOS when iosAppId.isNotEmpty => FirebaseOptions(
        apiKey: iosApiKey,
        appId: iosAppId,
        messagingSenderId: messagingSenderId,
        projectId: projectId,
        storageBucket: storageBucket.isEmpty ? null : storageBucket,
        iosBundleId: iosBundleId.isEmpty ? null : iosBundleId,
      ),
      _ => null,
    };
  }
}
