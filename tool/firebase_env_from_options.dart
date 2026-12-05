// Ubah `lib/firebase_options.dart` (hasil `flutterfire configure`, sudah
// di-.gitignore) menjadi `firebase.env.json` untuk `--dart-define-from-file`.
//
//   dart run tool/firebase_env_from_options.dart [path/ke/firebase_options.dart]
//
// Output TIDAK boleh di-commit (repo publik) — sudah ada di .gitignore.
import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  final src = File(args.isEmpty ? 'lib/firebase_options.dart' : args.first);
  if (!src.existsSync()) {
    stderr.writeln(
      'Tidak menemukan ${src.path}. Jalankan `flutterfire configure` dulu.',
    );
    exit(1);
  }
  final text = src.readAsStringSync();

  Map<String, String> block(String name) {
    final m = RegExp(
      'static const FirebaseOptions $name = FirebaseOptions\\((.*?)\\);',
      dotAll: true,
    ).firstMatch(text);
    if (m == null) return {};
    return {
      for (final f in RegExp(r"(\w+):\s*'([^']*)'").allMatches(m.group(1)!))
        f.group(1)!: f.group(2)!,
    };
  }

  final android = block('android');
  final ios = block('ios');
  final common = android.isNotEmpty ? android : ios;
  if (common.isEmpty) {
    stderr.writeln('Blok android/ios tidak ditemukan di ${src.path}.');
    exit(1);
  }
  final env = {
    'FIREBASE_PROJECT_ID': common['projectId'] ?? '',
    'FIREBASE_MESSAGING_SENDER_ID': common['messagingSenderId'] ?? '',
    'FIREBASE_STORAGE_BUCKET': common['storageBucket'] ?? '',
    'FIREBASE_ANDROID_API_KEY': android['apiKey'] ?? '',
    'FIREBASE_ANDROID_APP_ID': android['appId'] ?? '',
    'FIREBASE_IOS_API_KEY': ios['apiKey'] ?? '',
    'FIREBASE_IOS_APP_ID': ios['appId'] ?? '',
    'FIREBASE_IOS_BUNDLE_ID': ios['iosBundleId'] ?? '',
    'FIREBASE_FIRESTORE_DATABASE': 'akarsaku',
  };
  File(
    'firebase.env.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(env)}\n');
  stdout.writeln(
    'firebase.env.json dibuat (project: ${env['FIREBASE_PROJECT_ID']}).',
  );
  stdout.writeln(
    'Jalankan: flutter run --dart-define-from-file=firebase.env.json',
  );
}
