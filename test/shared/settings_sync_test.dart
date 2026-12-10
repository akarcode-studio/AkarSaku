import 'dart:convert';

import 'package:akarsaku/shared/providers/auth_providers.dart';
import 'package:akarsaku/shared/providers/customization_provider.dart';
import 'package:akarsaku/shared/providers/preferences_provider.dart';
import 'package:akarsaku/shared/services/settings_sync_service.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _wait([int ms = 600]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

Future<ProviderContainer> _container(FakeFirebaseFirestore db) async {
  SharedPreferences.setMockInitialValues({});
  final sp = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      firebaseEnabledProvider.overrideWithValue(true),
      currentUidProvider.overrideWithValue('u1'),
      firestoreProvider.overrideWithValue(db),
    ],
  );
  addTearDown(c.dispose);
  c.read(settingsSyncProvider);
  return c;
}

void main() {
  test('dokumen remote diterapkan ke perangkat ini', () async {
    final db = FakeFirebaseFirestore();
    await db.doc('users/u1/settings/app').set({
      'customization': jsonEncode({'accent': 'violet', 'locale': 'en'}),
      'themeMode': 'dark',
    });
    final c = await _container(db);
    await _wait();

    final s = c.read(customizationProvider);
    expect(s.accent, AccentPalette.violet);
    expect(s.locale, AppLocale.en);
    expect(c.read(themeModeProvider), ThemeMode.dark);
  });

  test('perubahan lokal dikirim ke Firestore', () async {
    final db = FakeFirebaseFirestore();
    final c = await _container(db);
    await _wait();
    await c.read(customizationProvider.notifier).setAccent(AccentPalette.rose);
    await _wait();

    final data = (await db.doc('users/u1/settings/app').get()).data()!;
    expect(data['customization'], contains('"accent":"rose"'));
  });
}
