import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../../router/app_router.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/providers/auth_providers.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/providers/preferences_provider.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/i18n/app_text.dart';

/// Halaman Profil lengkap: identitas akun, kustomisasi avatar (foto/warna),
/// ringkasan aktivitas keuangan, preferensi penghasilan & gajian, dan keamanan akun.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'AS';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const _avatarThemes = <(String, String, List<Color>)>[
    ('emerald', 'Emerald', [AppTokens.brandEmerald, AppTokens.brandDeep]),
    ('ocean', 'Ocean', [Color(0xFF0EA5E9), Color(0xFF1E3A8A)]),
    ('sunset', 'Sunset', [Color(0xFFF97316), Color(0xFFBE185D)]),
    ('midnight', 'Midnight', [Color(0xFF4F46E5), Color(0xFF0F172A)]),
    ('gold', 'Gold', [Color(0xFFEAB308), Color(0xFF854D0E)]),
  ];

  late final TextEditingController _nameCtrl;
  late IncomeType _incomeType;
  late int _payday;
  late String _currency;
  String? _avatarPath;
  String _avatarTheme = 'emerald';
  bool _dirty = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = ref.read(financeProvider).profile;
    final prefs = ref.read(sharedPreferencesProvider);
    _nameCtrl = TextEditingController(text: p.displayName);
    _incomeType = p.incomeType;
    _payday = p.paydayDate;
    _currency = p.displayCurrency;
    _avatarPath = prefs.getString(PrefKeys.profileAvatarPath);
    _avatarTheme = prefs.getString(PrefKeys.profileAvatarTheme) ?? 'emerald';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  List<Color> _gradientFor(String key) => _avatarThemes
      .firstWhere((e) => e.$1 == key, orElse: () => _avatarThemes.first)
      .$3;

  Future<void> _pickAvatarPhoto() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    final path = files.isEmpty ? null : files.first.path;
    if (path != null && mounted) {
      HapticFeedback.lightImpact();
      await ref
          .read(sharedPreferencesProvider)
          .setString(PrefKeys.profileAvatarPath, path);
      setState(() => _avatarPath = path);
    }
  }

  Future<void> _clearAvatarPhoto() async {
    HapticFeedback.selectionClick();
    await ref
        .read(sharedPreferencesProvider)
        .remove(PrefKeys.profileAvatarPath);
    if (mounted) setState(() => _avatarPath = null);
  }

  Future<void> _selectAvatarTheme(String key) async {
    HapticFeedback.selectionClick();
    await ref
        .read(sharedPreferencesProvider)
        .setString(PrefKeys.profileAvatarTheme, key);
    if (mounted) setState(() => _avatarTheme = key);
  }

  Future<void> _saveProfile() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    HapticFeedback.mediumImpact();
    try {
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
      if (mounted) {
        setState(() => _dirty = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil berhasil disimpan.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _sendPasswordReset(String email) async {
    HapticFeedback.lightImpact();
    try {
      await ref.read(firebaseAuthProvider).sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Link reset password dikirim ke $email.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengirim email reset password.')),
        );
      }
    }
  }

  Future<void> _confirmAndResetData() async {
    HapticFeedback.mediumImpact();
    final ctrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final ready = ctrl.text.trim().toUpperCase() == 'RESET';
          return AlertDialog(
            title: Text(ctx.str('Reset Semua Data?')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ctx.str(
                    'Seluruh rekening, mutasi, riwayat impor PDF, tagihan, budget, target tabungan, dan patungan akan dihapus permanen agar kamu mulai bersih dari 0.',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: ctx.str('Ketik RESET untuk konfirmasi'),
                    hintText: 'RESET',
                    isDense: true,
                  ),
                  onChanged: (_) => setDialogState(() {}),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(ctx.str('Batal')),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTokens.semanticRose,
                ),
                onPressed: ready ? () => Navigator.of(ctx).pop(true) : null,
                child: Text(ctx.str('Hapus & Mulai dari 0')),
              ),
            ],
          );
        },
      ),
    );
    ctrl.dispose();
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await ref.read(financeProvider.notifier).resetAllData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.str('Semua data berhasil direset. Mulai baru dari 0!'),
          ),
        ),
      );
      if (!ref.read(firebaseEnabledProvider)) {
        context.go('/hari-ini');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.str('Gagal mereset data. Coba lagi.')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final finance = ref.watch(financeProvider);
    final authUser = ref.watch(authUserProvider).value;
    final firebaseOn = ref.watch(firebaseEnabledProvider);
    final t = context.tokens;

    final verifiedPdfCount = finance.transactions
        .where((tx) => tx.isVerifiedByPdf)
        .length;
    final avatarFile = _avatarPath != null && File(_avatarPath!).existsSync()
        ? File(_avatarPath!)
        : null;
    final joined = authUser?.metadata.creationTime;
    final joinedText = joined == null
        ? null
        : 'Bergabung ${joined.day}/${joined.month}/${joined.year}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Saya'),
        actions: [
          if (_dirty)
            TextButton(
              onPressed: _saving ? null : _saveProfile,
              child: const Text(
                'Simpan',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          // ── 1. Hero Header Profil & Avatar ──
          BentoCard(
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    GestureDetector(
                      onTap: _pickAvatarPhoto,
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: _gradientFor(_avatarTheme),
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
                                ProfileScreen.initialsOf(_nameCtrl.text),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            : null,
                      ),
                    ),
                    Material(
                      color: AppTokens.brandEmerald,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _pickAvatarPhoto,
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.camera_alt_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _nameCtrl.text.trim().isEmpty
                      ? finance.profile.displayName
                      : _nameCtrl.text.trim(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (authUser?.email != null && authUser!.email!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    authUser.email!,
                    style: TextStyle(color: t.textMuted, fontSize: 13),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    _PillBadge(
                      icon: firebaseOn
                          ? Icons.cloud_done_rounded
                          : Icons.phone_android_rounded,
                      label: firebaseOn
                          ? 'Cloud Sync · akarsaku'
                          : 'Mode Lokal',
                      color: firebaseOn
                          ? AppTokens.brandEmerald
                          : AppTokens.semanticAmber,
                    ),
                    if (joinedText != null)
                      _PillBadge(
                        icon: Icons.calendar_today_rounded,
                        label: joinedText,
                        color: t.textMuted,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final (key, label, colors) in _avatarThemes)
                      ChoiceChip(
                        avatar: CircleAvatar(
                          backgroundColor: colors.first,
                          radius: 7,
                        ),
                        label: Text(label),
                        selected: avatarFile == null && _avatarTheme == key,
                        onSelected: (_) async {
                          if (avatarFile != null) await _clearAvatarPhoto();
                          await _selectAvatarTheme(key);
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),

          // ── 2. Ringkasan Aktivitas Keuangan (2x2 Bento) ──
          BentoCard(
            title: 'Ringkasan Akun Saya',
            trailing: TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              onPressed: () => context.push(AppRoutes.mutations),
              child: const Text('Mutasi'),
            ),
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 2.3,
              children: [
                _StatTile(
                  icon: Icons.account_balance_wallet_rounded,
                  label: 'Rekening',
                  value: '${finance.accounts.length}',
                ),
                _StatTile(
                  icon: Icons.receipt_long_rounded,
                  label: 'Mutasi ($verifiedPdfCount PDF)',
                  value: '${finance.transactions.length}',
                ),
                _StatTile(
                  icon: Icons.event_repeat_rounded,
                  label: 'Komitmen',
                  value: '${finance.commitments.length}',
                ),
                _StatTile(
                  icon: Icons.flag_rounded,
                  label: 'Target & Budget',
                  value: '${finance.goals.length + finance.budgets.length}',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),

          // ── 3. Identitas Finansial (Editable) ──
          BentoCard(
            title: 'Identitas & Profil Finansial',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: context.str('Nama Tampilan'),
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() => _dirty = true),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<IncomeType>(
                  initialValue: _incomeType,
                  decoration: InputDecoration(
                    labelText: context.str(
                      'Jenis Penghasilan (Cadangan Jatah Harian)',
                    ),
                    isDense: true,
                  ),
                  items: [
                    for (final i in IncomeType.values)
                      DropdownMenuItem(
                        value: i,
                        child: Text(
                          '${i.label} (cadangan ${(i.reserveFactor * 100).round()}%)',
                        ),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _incomeType = v;
                        _dirty = true;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _payday,
                        decoration: InputDecoration(
                          labelText: context.str('Tanggal Gajian'),
                          isDense: true,
                        ),
                        items: [
                          for (var d = 1; d <= 31; d++)
                            DropdownMenuItem(value: d, child: Text('Tgl $d')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _payday = v;
                              _dirty = true;
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _currency,
                        decoration: InputDecoration(
                          labelText: context.str('Mata Uang Utama'),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'IDR',
                            child: Text('IDR (Rp)'),
                          ),
                          DropdownMenuItem(
                            value: 'USD',
                            child: Text('USD (\$)'),
                          ),
                          DropdownMenuItem(
                            value: 'SGD',
                            child: Text('SGD (S\$)'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _currency = v;
                              _dirty = true;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('save-profile-btn'),
                    onPressed: (_dirty && !_saving) ? _saveProfile : null,
                    child: Text(_saving ? 'Menyimpan...' : 'Simpan Perubahan'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),

          // ── 4. Akun & Keamanan ──
          BentoCard(
            title: 'Akun & Keamanan',
            child: Column(
              children: [
                if (firebaseOn && authUser?.email != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.lock_reset_rounded),
                    title: const Text('Ubah Password'),
                    subtitle: Text(
                      'Kirim tautan reset ke ${authUser!.email}',
                      style: TextStyle(color: t.textMuted, fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _sendPasswordReset(authUser.email!),
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.tune_rounded),
                  title: const Text('Pengaturan Aplikasi'),
                  subtitle: Text(
                    'Tema, latar ambien, Privacy Mode, biometrik',
                    style: TextStyle(color: t.textMuted, fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.pop(),
                ),
                const Divider(),
                ListTile(
                  key: const Key('reset-all-data-tile'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.restart_alt_rounded,
                    color: AppTokens.semanticRose,
                  ),
                  title: Text(
                    context.str('Reset Semua Data (Mulai dari 0)'),
                    style: const TextStyle(
                      color: AppTokens.semanticRose,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    context.str(
                      'Hapus semua rekening, mutasi, dan riwayat impor PDF',
                    ),
                    style: TextStyle(color: t.textMuted, fontSize: 12),
                  ),
                  onTap: _saving ? null : _confirmAndResetData,
                ),
                if (firebaseOn) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.logout_rounded,
                      color: AppTokens.semanticRose,
                    ),
                    title: const Text(
                      'Keluar dari Akun',
                      style: TextStyle(
                        color: AppTokens.semanticRose,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () => signOutAll(ref.read(firebaseAuthProvider)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  const _PillBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: t.borderSubtle,
        borderRadius: BorderRadius.circular(AppTokens.radiusSmall),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTokens.brandEmerald),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: t.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
