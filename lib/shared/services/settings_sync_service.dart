import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/ambient_backdrop.dart';
import '../providers/auth_providers.dart';
import '../providers/customization_provider.dart';
import '../providers/preferences_provider.dart';

/// Sinkronisasi pengaturan tampilan lintas perangkat lewat
/// `users/{uid}/settings/app` (tema, aksen, layout Home, rasio budget,
/// kategori kustom). Privacy Mode & kunci biometrik sengaja tetap per-perangkat.
///
/// Snapshot pertama: bila dokumen sudah ada, perangkat ini mengikutinya;
/// bila belum, pengaturan lokal dijadikan versi awal. Setelah itu perubahan
/// terakhir menang (last-write-wins).
final settingsSyncProvider = Provider<void>((ref) {
  if (!ref.watch(firebaseEnabledProvider)) return;
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return;
  final doc = ref.read(firestoreProvider).doc('users/$uid/settings/app');
  final custom = ref.read(customizationProvider.notifier);

  Map<String, String> local() => {
    'customization': custom.json,
    'themeMode': ref.read(themeModeProvider).name,
    'ambientPreset': ref.read(ambientPresetProvider).name,
  };

  var remote = <String, String>{};
  Timer? debounce;

  void push() {
    final next = local();
    if (mapEquals(next, remote)) return;
    remote = next;
    doc
        .set({...next, 'updatedAt': FieldValue.serverTimestamp()})
        .catchError((Object _) {});
  }

  // Debounce: sebuah apply dari remote mengubah beberapa provider berurutan;
  // push ditunda sampai semuanya selesai agar tidak menulis balik nilai lama.
  void schedulePush() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 400), push);
  }

  ref
    ..listen(customizationProvider, (_, _) => schedulePush())
    ..listen(themeModeProvider, (_, _) => schedulePush())
    ..listen(ambientPresetProvider, (_, _) => schedulePush());

  final sub = doc.snapshots().listen((d) {
    final m = d.data();
    if (m == null) {
      push();
      return;
    }
    remote = {
      for (final e in m.entries)
        if (e.value is String) e.key: e.value as String,
    };
    final c = remote['customization'];
    if (c != null && c != custom.json) custom.applyRemote(c);
    final theme = ThemeMode.values.asNameMap()[remote['themeMode']];
    if (theme != null) ref.read(themeModeProvider.notifier).set(theme);
    final preset = remote['ambientPreset'];
    if (preset != null) {
      ref
          .read(ambientPresetProvider.notifier)
          .set(AmbientPreset.fromName(preset));
    }
  }, onError: (Object _) {});

  ref.onDispose(() {
    debounce?.cancel();
    sub.cancel();
  });
});
