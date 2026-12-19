import 'package:cupertino_ui/cupertino_ui.dart' hide Text;
import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/i18n/app_text.dart';

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/bento_card.dart';
import 'changelog_screen.dart';
import 'about_screen.dart';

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
              // Profile Card
              BentoCard(
                palette: p,
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF10B981), Color(0xFF0B3C2D)],
                        ),
                        border: Border.all(color: p.accent, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        state.userName[0].toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.userName,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            state.userEmail,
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
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Kepadatan Kartu',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                        SegmentedButton<AkarDensity>(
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
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Keamanan & Aplikasi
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
                      leading: Icon(Icons.history_rounded, color: p.accent),
                      title: Text(
                        'Changelog (Riwayat Pembaruan)',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Lihat apa yang baru di v1.6.0',
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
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
                      leading: Icon(
                        Icons.info_outline_rounded,
                        color: p.accent,
                      ),
                      title: Text(
                        'Tentang AkarSaku',
                        style: TextStyle(
                          color: p.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'v1.6.0 · Akarcode Studio',
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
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
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.restart_alt_rounded,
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
                        style: TextStyle(color: p.textSecondary, fontSize: 12),
                      ),
                      onTap: () => _confirmReset(context, state, p),
                    ),
                    Divider(color: p.border, height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.logout_rounded,
                        color: p.textSecondary,
                      ),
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
                      onTap: () {
                        Navigator.of(context).pop();
                        state.onSignOut?.call();
                      },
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
