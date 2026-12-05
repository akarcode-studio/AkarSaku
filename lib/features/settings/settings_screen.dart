import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/ambient_backdrop.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/providers/auth_providers.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/providers/preferences_provider.dart';
import '../../shared/providers/privacy_mode_provider.dart';
import 'app_lock.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final privacy = ref.watch(privacyModeProvider);
    final lock = ref.watch(biometricLockEnabledProvider);
    final mode = ref.watch(themeModeProvider);
    final preset = ref.watch(ambientPresetProvider);
    final profile = ref.watch(financeProvider).profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Privacy Mode'),
            subtitle: const Text('Samarkan semua nominal & teks notifikasi'),
            value: privacy,
            onChanged: ref.read(privacyModeProvider.notifier).set,
          ),
          SwitchListTile(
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
          const Divider(),
          ListTile(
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
          const Divider(),
          ListTile(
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
          const Divider(),
          if (ref.watch(firebaseEnabledProvider))
            ListTile(
              key: const Key('sign-out'),
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Keluar'),
              subtitle: Text(ref.watch(authUserProvider).value?.email ?? ''),
              onTap: () => ref.read(firebaseAuthProvider).signOut(),
            )
          else
            const ListTile(
              title: Text('Mode Demo'),
              subtitle: Text(
                'Data contoh lokal. Sinkronisasi Firebase aktif setelah proyek Firebase dikonfigurasi.',
              ),
            ),
        ],
      ),
    );
  }
}
