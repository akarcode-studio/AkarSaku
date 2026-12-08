import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/ambient_backdrop.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/providers/auth_providers.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/providers/preferences_provider.dart';
import '../../shared/providers/privacy_mode_provider.dart';
import '../../shared/widgets/bento_card.dart';
import 'app_lock.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'AS';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final privacy = ref.watch(privacyModeProvider);
    final lock = ref.watch(biometricLockEnabledProvider);
    final mode = ref.watch(themeModeProvider);
    final preset = ref.watch(ambientPresetProvider);
    final finance = ref.watch(financeProvider);
    final profile = finance.profile;
    final authUser = ref.watch(authUserProvider).value;
    final t = context.tokens;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Kartu Profil User ──
          BentoCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppTokens.brandEmerald, AppTokens.brandDeep],
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _initials(profile.displayName),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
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
                              style: TextStyle(
                                color: t.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            '${profile.incomeType.label} · Gajian tgl ${profile.paydayDate}',
                            style: TextStyle(color: t.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      key: const Key('edit-profile-btn'),
                      tooltip: 'Edit Profil',
                      onPressed: () => _EditProfileSheet.show(context),
                      icon: const Icon(Icons.edit_rounded, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _ProfileStat(
                      label: 'Rekening',
                      value: '${finance.accounts.length}',
                    ),
                    _ProfileStat(
                      label: 'Mutasi',
                      value: '${finance.transactions.length}',
                    ),
                    _ProfileStat(
                      label: 'Target',
                      value: '${finance.goals.length}',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Keamanan & Privasi ──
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

          // ── Pengaturan Finansial ──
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

          // ── Tampilan ──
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
              leading: const Icon(
                Icons.logout_rounded,
                color: AppTokens.semanticRose,
              ),
              title: const Text(
                'Keluar',
                style: TextStyle(color: AppTokens.semanticRose),
              ),
              subtitle: Text(authUser?.email ?? ''),
              onTap: () => ref.read(firebaseAuthProvider).signOut(),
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

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: context.tokens.borderSubtle.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            label,
            style: TextStyle(color: context.tokens.textMuted, fontSize: 11),
          ),
        ],
      ),
    ),
  );
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet();

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _EditProfileSheet(),
  );

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  late final TextEditingController _nameCtrl;
  late IncomeType _incomeType;
  late int _payday;
  late String _currency;

  @override
  void initState() {
    super.initState();
    final p = ref.read(financeProvider).profile;
    _nameCtrl = TextEditingController(text: p.displayName);
    _incomeType = p.incomeType;
    _payday = p.paydayDate;
    _currency = p.displayCurrency;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    HapticFeedback.lightImpact();
    final current = ref.read(financeProvider).profile;
    await ref
        .read(financeProvider.notifier)
        .updateProfile(
          current.copyWith(
            displayName: name,
            incomeType: _incomeType,
            paydayDate: _payday,
            displayCurrency: _currency,
          ),
        );
    if (ref.read(firebaseEnabledProvider)) {
      try {
        await ref
            .read(firebaseAuthProvider)
            .currentUser
            ?.updateDisplayName(name);
      } catch (_) {}
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: t.bgCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusHero),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Edit Profil',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama Tampilan',
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<IncomeType>(
              initialValue: _incomeType,
              decoration: const InputDecoration(
                labelText: 'Jenis Penghasilan',
                isDense: true,
              ),
              items: [
                for (final i in IncomeType.values)
                  DropdownMenuItem(value: i, child: Text(i.label)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _incomeType = v);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _payday,
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Gajian',
                      isDense: true,
                    ),
                    items: [
                      for (var d = 1; d <= 31; d++)
                        DropdownMenuItem(value: d, child: Text('Tanggal $d')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _payday = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _currency,
                    decoration: const InputDecoration(
                      labelText: 'Mata Uang',
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'IDR', child: Text('IDR (Rp)')),
                      DropdownMenuItem(value: 'USD', child: Text('USD (\$)')),
                      DropdownMenuItem(value: 'SGD', child: Text('SGD (S\$)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _currency = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Simpan Profil'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
