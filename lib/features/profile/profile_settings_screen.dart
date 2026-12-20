import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' hide Text;
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/constants/owner.dart';
import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/bento_card.dart';
import '../../shared/i18n/app_text.dart';
import 'about_screen.dart';
import 'changelog_screen.dart';
import '../../core/theme/akar_icons.dart';

class ProfileSettingsScreen extends StatelessWidget {
  final AkarSakuUiState state;

  const ProfileSettingsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = state.palette;
        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            backgroundColor: p.canvas,
            elevation: 0,
            title: Text(
              'Profil & Pengaturan',
              style: TextStyle(
                color: p.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
            iconTheme: IconThemeData(color: p.textPrimary),
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              // Profile Card (tappable untuk Edit Profil & ganti Foto)
              BentoCard(
                palette: p,
                child: Column(
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => _pickProfilePhoto(context, state),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF10B981),
                                      Color(0xFF0B3C2D),
                                    ],
                                  ),
                                  border: Border.all(color: p.accent, width: 2),
                                ),
                                clipBehavior: Clip.antiAlias,
                                alignment: Alignment.center,
                                child:
                                    state.avatarPath != null &&
                                        File(state.avatarPath!).existsSync()
                                    ? Image.file(
                                        File(state.avatarPath!),
                                        width: 60,
                                        height: 60,
                                        fit: BoxFit.cover,
                                      )
                                    : Text(
                                        (state.userName.isNotEmpty
                                                ? state.userName[0]
                                                : 'A')
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                              ),
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: p.accent,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: p.card, width: 2),
                                  ),
                                  child: Icon(
                                    AkarIcons.camera,
                                    size: 11,
                                    color: p.onAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: p.textPrimary,
                                ),
                              ),
                              Text(
                                state.userEmail.isEmpty
                                    ? 'Akun Cloud Aktif'
                                    : state.userEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Penghasilan: ${state.incomeType} · Gajian tgl ${state.paydayDate}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: () =>
                            _showEditProfileSheet(context, state, p),
                        icon: const Icon(AkarIcons.edit, size: 16),
                        label: const Text(
                          'Edit Profil',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Personalisasi Tampilan
              _SectionTitle('PERSONALISASI TAMPILAN', p),
              BentoCard(
                palette: p,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Mode Gelap (Obsidian)',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Matikan untuk Alabaster Light',
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                      ),
                      value: state.isDark,
                      activeThumbColor: p.accent,
                      onChanged: (_) => state.toggleTheme(),
                    ),
                    Divider(color: p.border),
                    const SizedBox(height: 8),
                    Text(
                      '5 Warna Aksen (Semantik Terkunci)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: AkarAccent.values.map((ac) {
                        final sel = state.accent == ac;
                        return GestureDetector(
                          onTap: () => state.setAccent(ac),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: state.isDark
                                  ? ac.darkAccent
                                  : ac.lightAccent,
                              shape: BoxShape.circle,
                              border: sel
                                  ? Border.all(color: p.textPrimary, width: 3)
                                  : null,
                            ),
                            child: sel
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '4 Preset Latar Ambien',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: AkarAmbient.values.map((amb) {
                        return ChoiceChip(
                          label: Text(amb.label),
                          selected: state.ambient == amb,
                          onSelected: (_) => state.setAmbient(amb),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Kepadatan Kartu',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<AkarDensity>(
                        segments: const [
                          ButtonSegment(
                            value: AkarDensity.comfortable,
                            label: Text('Nyaman'),
                          ),
                          ButtonSegment(
                            value: AkarDensity.compact,
                            label: Text('Ringkas'),
                          ),
                        ],
                        selected: {state.density},
                        onSelectionChanged: (s) => state.setDensity(s.first),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Keamanan & Aplikasi
              // Notifikasi
              _SectionTitle('NOTIFIKASI', p),
              BentoCard(
                palette: p,
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Pengingat Harian 20:00',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Ingatkan untuk catat pengeluaran setiap malam',
                        style: TextStyle(
                          color: p.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      value: state.dailyReminderEnabled,
                      activeThumbColor: p.accent,
                      onChanged: (v) => state.onSetDailyReminder?.call(v),
                    ),
                    Divider(color: p.border, height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AkarIcons.notification, color: p.accent),
                      title: Text(
                        'Tes Notifikasi Sekarang',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      trailing: Icon(
                        AkarIcons.chevronRight,
                        color: p.textSecondary,
                      ),
                      onTap: () {
                        state.onTestNotification?.call();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Notifikasi uji dikirim!'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              _SectionTitle('KEAMANAN & APLIKASI', p),
              BentoCard(
                palette: p,
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Privacy Mode (Rp ••••••)',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      value: state.privacyMode,
                      activeThumbColor: p.accent,
                      onChanged: (_) => state.togglePrivacy(),
                    ),
                    Divider(color: p.border, height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Bahasa / Language',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      trailing: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'ID', label: Text('ID')),
                          ButtonSegment(value: 'EN', label: Text('EN')),
                        ],
                        selected: {state.language},
                        onSelectionChanged: (s) => state.setLanguage(s.first),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Info & Ekosistem (Changelog + About)
              _SectionTitle('INFO & EKOSISTEM', p),
              BentoCard(
                palette: p,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AkarIcons.history, color: p.accent),
                      title: Text(
                        'Changelog (Riwayat Pembaruan)',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Lihat apa yang baru di v1.8.0',
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                      ),
                      trailing: Icon(
                        AkarIcons.chevronRight,
                        color: p.textSecondary,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        CupertinoPageRoute(
                          builder: (_) => ChangelogScreen(state: state),
                        ),
                      ),
                    ),
                    Divider(color: p.border, height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AkarIcons.info, color: p.accent),
                      title: Text(
                        'Tentang AkarSaku',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'v1.8.0 · Akarcode Studio',
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                      ),
                      trailing: Icon(
                        AkarIcons.chevronRight,
                        color: p.textSecondary,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        CupertinoPageRoute(
                          builder: (_) => AboutScreen(state: state),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Akun & Data (Reset Data + Keluar)
              _SectionTitle('AKUN & DATA', p),
              BentoCard(
                palette: p,
                child: Column(
                  children: [
                    if (FirebaseAuth.instance.currentUser?.uid ==
                        kOwnerUid) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          AkarIcons.reset,
                          color: AkarSemanticColors.danger,
                        ),
                        title: const Text(
                          'Reset Semua Data',
                          style: TextStyle(
                            color: AkarSemanticColors.danger,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          'Hapus seluruh rekening, mutasi, budget & tabungan (mulai dari 0)',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        onTap: () => _confirmReset(context, state, p),
                      ),
                      Divider(color: p.border, height: 1),
                    ],
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(AkarIcons.logout, color: p.textSecondary),
                      title: Text(
                        'Keluar Akun',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        state.userEmail.isEmpty
                            ? 'Keluar dari sesi cloud saat ini'
                            : state.userEmail,
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                      ),
                      onTap: () => _confirmSignOut(context, state, p),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickProfilePhoto(
    BuildContext context,
    AkarSakuUiState state,
  ) async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.image);
      final path = files.isEmpty ? null : files.first.path;
      if (path != null && path.isNotEmpty) {
        state.updateProfile(photoPath: path);
      }
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuka galeri foto'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showEditProfileSheet(
    BuildContext context,
    AkarSakuUiState state,
    AkarPalette p,
  ) async {
    final nameCtrl = TextEditingController(text: state.userName);
    final paydayCtrl = TextEditingController(text: '${state.paydayDate}');
    String selectedIncome = state.incomeType;
    String? draftPhoto = state.avatarPath;
    bool clearPhoto = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final hasPhoto =
              draftPhoto != null &&
              draftPhoto!.isNotEmpty &&
              File(draftPhoto!).existsSync();
          return Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(color: p.border),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Edit Profil',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Foto Profil
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF10B981), Color(0xFF0B3C2D)],
                          ),
                          border: Border.all(color: p.accent, width: 2),
                        ),
                        clipBehavior: Clip.antiAlias,
                        alignment: Alignment.center,
                        child: hasPhoto
                            ? Image.file(
                                File(draftPhoto!),
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              )
                            : Text(
                                (nameCtrl.text.trim().isNotEmpty
                                        ? nameCtrl.text.trim()[0]
                                        : 'A')
                                    .toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                      ),
                      const SizedBox(width: 14),
                      Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () async {
                              final files = await FilePicker.pickFiles(
                                type: FileType.image,
                              );
                              final path = files.isEmpty
                                  ? null
                                  : files.first.path;
                              if (path != null && path.isNotEmpty) {
                                setModalState(() {
                                  draftPhoto = path;
                                  clearPhoto = false;
                                });
                              }
                            },
                            icon: const Icon(AkarIcons.photo, size: 16),
                            label: Text(hasPhoto ? 'Ganti Foto' : 'Pilih Foto'),
                          ),
                          if (hasPhoto)
                            TextButton(
                              onPressed: () => setModalState(() {
                                draftPhoto = null;
                                clearPhoto = true;
                              }),
                              child: const Text(
                                'Hapus Foto',
                                style: TextStyle(
                                  color: AkarSemanticColors.danger,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Nama
                  TextField(
                    controller: nameCtrl,
                    onChanged: (_) => setModalState(() {}),
                    style: TextStyle(color: p.textPrimary),
                    decoration: InputDecoration(
                      labelText: ctx.str('Nama Lengkap'),
                      filled: true,
                      fillColor: p.cardElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Email (info akun cloud login)
                  TextField(
                    enabled: false,
                    controller: TextEditingController(
                      text: state.userEmail.isEmpty ? '-' : state.userEmail,
                    ),
                    style: TextStyle(color: p.textSecondary),
                    decoration: InputDecoration(
                      labelText: ctx.str('Email Akun (Google / Cloud)'),
                      filled: true,
                      fillColor: p.cardElevated.withValues(alpha: 0.6),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Tanggal Gajian
                  TextField(
                    controller: paydayCtrl,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: p.textPrimary),
                    decoration: InputDecoration(
                      labelText: ctx.str('Tanggal Gajian (1-31)'),
                      filled: true,
                      fillColor: p.cardElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Tipe Penghasilan
                  Text(
                    'Tipe Penghasilan',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: ['Tetap', 'Campuran', 'Tidak Tentu'].map((inc) {
                      return ChoiceChip(
                        label: Text(inc),
                        selected: selectedIncome == inc,
                        onSelected: (_) =>
                            setModalState(() => selectedIncome = inc),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        final payday = int.tryParse(paydayCtrl.text.trim());
                        state.updateProfile(
                          name: name.isEmpty ? null : name,
                          payday: payday,
                          income: selectedIncome,
                          photoPath: clearPhoto ? null : draftPhoto,
                          clearPhoto: clearPhoto,
                        );
                        Navigator.pop(ctx);
                      },
                      child: const Text(
                        'Simpan Profil',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmSignOut(
    BuildContext context,
    AkarSakuUiState state,
    AkarPalette p,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        title: Text(
          'Keluar Akun?',
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Kamu akan keluar dari sesi cloud saat ini. Data tetap aman tersimpan di akun cloud kamu.',
          style: TextStyle(color: p.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AkarSemanticColors.danger,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (context.mounted) Navigator.of(context).pop();
    state.onSignOut?.call();
  }

  Future<void> _confirmReset(
    BuildContext context,
    AkarSakuUiState state,
    AkarPalette p,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        title: Text(
          'Reset Semua Data?',
          style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Seluruh rekening, transaksi, tagihan, budget, dan target tabungan di cloud akan dihapus permanen dan mulai dari 0.',
          style: TextStyle(color: p.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AkarSemanticColors.danger,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Reset ke 0'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await state.onResetAllData?.call();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Semua data berhasil direset ke 0'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  final AkarPalette palette;
  const _SectionTitle(this.text, this.palette);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
          color: palette.textSecondary,
        ),
      ),
    );
  }
}
