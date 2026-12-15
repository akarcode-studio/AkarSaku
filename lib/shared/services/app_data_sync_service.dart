import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/capture/import/category_guesser.dart';
import '../../features/capture/import/statement_fingerprint.dart';
import '../../features/commitments/domain/wishlist_and_challenge_provider.dart';
import '../../features/wallet/domain/split_bill_provider.dart';
import '../providers/auth_providers.dart';
import '../providers/preferences_provider.dart';

/// Sinkronisasi seluruh data tambahan user (Patungan/Split Bill, Wishlist &
/// Tantangan 7 Hari, Fingerprint PDF, dan Aturan Kategori yang Dipelajari)
/// secara real-time dengan Firestore `users/{uid}/app_data/{docId}` sehingga
/// 100% data aplikasi berbasis database & selalu sinkron lintas perangkat.
final appDataSyncProvider = Provider<void>((ref) {
  if (!ref.watch(firebaseEnabledProvider)) return;
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return;

  final db = ref.read(firestoreProvider);
  final prefs = ref.read(sharedPreferencesProvider);
  final splitBills = ref.read(splitBillProvider.notifier);
  final impulse = ref.read(impulseBrakeProvider.notifier);

  final subs = <StreamSubscription<Object?>>[];
  final timers = <String, Timer?>{};
  final remoteCache = <String, String>{};

  void pushDoc(String docId, String payload) {
    if (remoteCache[docId] == payload) return;
    remoteCache[docId] = payload;
    db
        .doc('users/$uid/app_data/$docId')
        .set({'payload': payload, 'updatedAt': FieldValue.serverTimestamp()})
        .catchError((Object _) {});
  }

  void schedulePush(String docId, String Function() readLocal) {
    timers[docId]?.cancel();
    timers[docId] = Timer(
      const Duration(milliseconds: 350),
      () => pushDoc(docId, readLocal()),
    );
  }

  void watchDoc(
    String docId,
    String Function() readLocal,
    Future<void> Function(String payload) applyRemote,
  ) {
    final sub = db.doc('users/$uid/app_data/$docId').snapshots().listen((snap) {
      final raw = snap.data()?['payload'];
      if (raw is! String) {
        final localVal = readLocal();
        if (localVal != '[]' && localVal != '{}') {
          pushDoc(docId, localVal);
        }
        return;
      }
      remoteCache[docId] = raw;
      if (raw != readLocal()) {
        applyRemote(raw);
      }
    }, onError: (Object _) {});
    subs.add(sub);
  }

  // 1. Split Bill / Patungan
  watchDoc('split_bills', () => splitBills.json, splitBills.applyRemote);
  ref.listen(
    splitBillProvider,
    (_, _) => schedulePush('split_bills', () => splitBills.json),
  );

  // 2. Wishlist & Tantangan 7 Hari
  watchDoc('impulse_brake', () => impulse.json, impulse.applyRemote);
  ref.listen(
    impulseBrakeProvider,
    (_, _) => schedulePush('impulse_brake', () => impulse.json),
  );

  // 3. Fingerprint Riwayat Impor PDF
  watchDoc(
    'imported_statements',
    () => StatementFingerprint.exportJson(prefs),
    (raw) => StatementFingerprint.applyRemote(prefs, raw),
  );
  void onFingerprintChanged() => schedulePush(
    'imported_statements',
    () => StatementFingerprint.exportJson(prefs),
  );
  StatementFingerprint.revision.addListener(onFingerprintChanged);

  // 4. Aturan Kategori yang Dipelajari
  watchDoc(
    'learned_rules',
    CategoryGuesser.exportJson,
    (raw) => CategoryGuesser.applyRemote(prefs, raw),
  );
  void onRulesChanged() =>
      schedulePush('learned_rules', CategoryGuesser.exportJson);
  CategoryGuesser.revision.addListener(onRulesChanged);

  ref.onDispose(() {
    StatementFingerprint.revision.removeListener(onFingerprintChanged);
    CategoryGuesser.revision.removeListener(onRulesChanged);
    for (final t in timers.values) {
      t?.cancel();
    }
    for (final s in subs) {
      s.cancel();
    }
  });
});
