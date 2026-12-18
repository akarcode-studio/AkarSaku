import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/ambient_backdrop.dart';
import '../../core/theme/app_tokens.dart';
import '../../router/app_router.dart';
import '../capture/notification/pending_captures.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/providers/auth_providers.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/providers/preferences_provider.dart';
import '../../shared/providers/privacy_mode_provider.dart';
import '../../shared/widgets/bento_card.dart';
import 'app_lock.dart';
import 'profile_screen.dart';
import '../../shared/i18n/app_text.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final privacy = ref.watch(privacyModeProvider);
    final lock = ref.watch(biometricLockEnabledProvider);
    final mode = ref.watch(themeModeProvider);
    final preset = ref.watch(ambientPresetProvider);
    final finance = ref.watch(financeProvider);
    final profile = finance.profile;
    final authUser = ref.watch(authUserProvider).value;
    final avatarPath = ref
        .watch(sharedPreferencesProvider)
        .getString(PrefKeys.profileAvatarPath);
    final avatarFile = avatarPath != null && File(avatarPath).existsSync()
        ? File(avatarPath)
        : null;
    final t = context.tokens;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // ── Kartu Profil → ketuk untuk buka Halaman Profil Saya ──
          BentoCard(
            padding: const EdgeInsets.all(12),
            onTap: () => context.push(AppRoutes.profile),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppTokens.brandEmerald, AppTokens.brandDeep],
                    ),
                    image: avatarFile == null
                        ? null
                        : DecorationImage(
                            image: FileImage(avatarFile),
                            fit: BoxFit.cover,
                          ),
                  ),
                  alignment: Alignment.center,
                  child: avatarFile == null
                      ? Text(
                          ProfileScreen.initialsOf(profile.displayName),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (authUser?.email != null &&
                          authUser!.email!.isNotEmpty)
                        Text(
                          authUser.email!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: t.textMuted, fontSize: 12),
                        ),
                      const SizedBox(height: 2),
                      const Text(
                        'Buka profil lengkap →',
                        style: TextStyle(
                          color: AppTokens.brandEmerald,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: t.textMuted),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // ── Keamanan & Privasi ──
          SwitchListTile(
            dense: true,
            title: const Text('Privacy Mode'),
            subtitle: const Text('Samarkan semua nominal & teks notifikasi'),
            value: privacy,
            onChanged: ref.read(privacyModeProvider.notifier).set,
          ),
          SwitchListTile(
            dense: true,
            title: const Text('Kunci Biometrik'),
            subtitle: const Text(
              'Face ID / sidik jari saat app dibuka kembali',
            ),
            value: lock,
            onChanged: (v) async {
              final n = ref.read(biometricLockEnabledProvider.notifier);
              if (v) {
                final ok = await n.enable(ref.read(localAuthProvider));
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Biometrik tidak tersedia di perangkat ini',
                      ),
                    ),
                  );
                }
              } else {
                await n.disable();
              }
            },
          ),
          ListTile(
            dense: true,
            title: const Text('Tempel notifikasi bank'),
            subtitle: const Text(
              'Salin teks notifikasi dari app bank, lalu ketuk di sini',
            ),
            trailing: const Icon(Icons.content_paste_rounded),
            onTap: () async {
              final clip = await Clipboard.getData(Clipboard.kTextPlain);
              final ok = ref
                  .read(pendingCapturesProvider.notifier)
                  .addFromText(clip?.text ?? '');
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Ditambahkan ke Hari Ini, tinggal ketuk Catat'
                        : 'Teks di clipboard bukan notifikasi transaksi',
                  ),
                ),
              );
            },
          ),
          if (Platform.isAndroid)
            ListTile(
              dense: true,
              title: const Text('Auto-capture notifikasi bank'),
              subtitle: const Text(
                'Izinkan akses notifikasi agar notif BCA, BRImo & Jago '
                'muncul di Hari Ini untuk dicatat 1 tap',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: BankNotificationChannel.openSettings,
            ),
          const Divider(height: 12),

          // ── Pengaturan Finansial ──
          ListTile(
            dense: true,
            title: const Text('Jenis penghasilan'),
            subtitle: Text(
              'Cadangan ${(profile.incomeType.reserveFactor * 100).round()}%',
            ),
            trailing: DropdownButton<IncomeType>(
              value: profile.incomeType,
              underline: const SizedBox(),
              items: [
                for (final i in IncomeType.values)
                  DropdownMenuItem(value: i, child: Text(i.label)),
              ],
              onChanged: (v) => ref
                  .read(financeProvider.notifier)
                  .updateProfile(profile.copyWith(incomeType: v)),
            ),
          ),
          ListTile(
            dense: true,
            title: const Text('Tanggal gajian'),
            trailing: DropdownButton<int>(
              value: profile.paydayDate,
              underline: const SizedBox(),
              items: [
                for (var d = 1; d <= 31; d++)
                  DropdownMenuItem(value: d, child: Text('$d')),
              ],
              onChanged: (v) => ref
                  .read(financeProvider.notifier)
                  .updateProfile(profile.copyWith(paydayDate: v)),
            ),
          ),
          const Divider(height: 12),

          // ── Tampilan ──
          ListTile(
            dense: true,
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Kustomisasi & Kategori'),
            subtitle: const Text(
              'Bahasa ID/EN, warna aksen, Bento, kategori custom',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(AppRoutes.customization),
          ),
          ListTile(
            dense: true,
            title: const Text('Tema'),
            trailing: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_rounded),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_rounded),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_rounded),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (v) =>
                  ref.read(themeModeProvider.notifier).set(v.first),
            ),
          ),
          ListTile(
            dense: true,
            title: const Text('Latar ambien'),
            subtitle: Wrap(
              spacing: 6,
              children: [
                for (final p in AmbientPreset.values)
                  ChoiceChip(
                    label: Text(p.label),
                    selected: p == preset,
                    onSelected: (_) =>
                        ref.read(ambientPresetProvider.notifier).set(p),
                  ),
              ],
            ),
          ),
          const Divider(height: 12),
          ListTile(
            dense: true,
            leading: const Icon(Icons.new_releases_outlined),
            title: const Text('Riwayat Pembaruan'),
            subtitle: const Text('Catatan fitur & perbaikan tiap versi'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/changelog'),
          ),
          ListTile(
            dense: true,
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('Tentang AkarSaku'),
            subtitle: const Text('v1.6.0 · Akarcode Studio & Lisensi'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/tentang'),
          ),
          const Divider(height: 12),

          if (ref.watch(firebaseEnabledProvider))
            ListTile(
              dense: true,
              key: const Key('sign-out'),
              leading: const Icon(
                Icons.logout_rounded,
                color: AppTokens.semanticRose,
              ),
              title: Text(
                context.strAs('Keluar', 'Sign Out'),
                style: TextStyle(color: AppTokens.semanticRose),
              ),
              subtitle: Text(authUser?.email ?? ''),
              onTap: () => signOutAll(ref.read(firebaseAuthProvider)),
            )
          else
            const ListTile(
              title: Text('Mode Lokal'),
              subtitle: Text(
                'Firebase belum dikonfigurasi: data hanya tersimpan sementara di perangkat ini.',
              ),
            ),
        ],
      ),
    );
  }
}
