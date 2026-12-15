import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/config/firebase_env.dart';

/// `true` bila Firebase berhasil diinisialisasi di `main()`.
/// Di-override di `main()`; default `false` = mode lokal.
final firebaseEnabledProvider = Provider<bool>((_) => false);

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (_) => FirebaseAuth.instance,
);
final firestoreProvider = Provider<FirebaseFirestore>(
  // Named database khusus AkarSaku (lihat README: Firebase).
  (_) => FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: FirebaseEnv.firestoreDatabase,
  ),
);

/// User yang sedang login (null = belum login / mode lokal).
final authUserProvider = StreamProvider<User?>((ref) {
  if (!ref.watch(firebaseEnabledProvider)) return Stream.value(null);
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

/// UID aktif, atau null.
final currentUidProvider = Provider<String?>(
  (ref) => ref.watch(authUserProvider).value?.uid,
);

var _googleSignInInitialized = false;

/// Sign in dengan Google (Android & iOS via google_sign_in v7).
/// Lempar exception bila gagal/dibatalkan.
Future<UserCredential> signInWithGoogle(FirebaseAuth auth) async {
  if (!_googleSignInInitialized) {
    await GoogleSignIn.instance.initialize(
      serverClientId: FirebaseEnv.webClientId.isEmpty
          ? null
          : FirebaseEnv.webClientId,
    );
    _googleSignInInitialized = true;
  }
  final account = await GoogleSignIn.instance.authenticate();
  final gAuth = account.authentication;
  final idToken = gAuth.idToken;
  if (idToken == null || idToken.isEmpty) {
    throw FirebaseAuthException(
      code: 'missing-google-id-token',
      message: 'Token Google tidak tersedia.',
    );
  }
  final credential = GoogleAuthProvider.credential(idToken: idToken);
  return auth.signInWithCredential(credential);
}

/// Keluar dari Firebase Auth sekaligus sesi Google Sign-In agar pemilih
/// akun Google muncul kembali saat login berikutnya.
Future<void> signOutAll(FirebaseAuth auth) async {
  if (_googleSignInInitialized) {
    try {
      await GoogleSignIn.instance.signOut();
    } on Object {
      // Abaikan bila belum pernah login Google.
    }
  }
  await auth.signOut();
}
