import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/i18n/app_text.dart';
import '../../shared/widgets/bento_card.dart';

enum _ChangeKind { added, improved, fixed }

class _ReleaseEntry {
  const _ReleaseEntry({
    required this.version,
    required this.date,
    required this.items,
  });

  final String version;
  final String date;
  final List<(_ChangeKind, String)> items;
}

const _releases = <_ReleaseEntry>[
  _ReleaseEntry(
    version: 'v1.6.0',
    date: '19 Des 2026',
    items: [
      (
        _ChangeKind.added,
        'Apple Wallet Vertical Card Stack + pengelompokan otomatis Multi-Pocket (Bank Jago, SeaBank, Jenius).',
      ),
      (
        _ChangeKind.added,
        'Review by Exception pada impor PDF (baris perlu tinjauan di atas, baris bersih terlipat rapi) + chunked WriteBatch per 400 operasi.',
      ),
      (
        _ChangeKind.added,
        'Pencarian global 1-tap di header semua tab, tombol aksi Mode Defisit, serta tekan lama tombol + untuk langsung Impor PDF.',
      ),
      (
        _ChangeKind.added,
        'Halaman Riwayat Pembaruan (Changelog), Tentang AkarSaku, dan Diagnostics Sheet (ketuk versi 5×).',
      ),
      (
        _ChangeKind.improved,
        'Design System v1.6.0: Obsidian Tonal Elevation, Smart Contrast pada aksen Mint & Amber, dan ikon resmi Logo Kit v2.',
      ),
    ],
  ),
  _ReleaseEntry(
    version: 'v1.3.0',
    date: '19 Des 2026',
    items: [
      (
        _ChangeKind.added,
        '100% Cloud Database Sync (Firestore akarsaku) & login Google Sign-In untuk Android dan iOS.',
      ),
      (
        _ChangeKind.added,
        'Reset Semua Data (Mulai dari 0) di halaman Profil dengan konfirmasi aman.',
      ),
      (
        _ChangeKind.improved,
        'Shimmer Skeleton, Animated Counter Jatah Harian & Net Worth, transisi tab halus, dan indikator status sync.',
      ),
      (
        _ChangeKind.fixed,
        'Perbaikan garis kuning Splash Screen, batasan 4 digit nomor kartu, dan 40+ terjemahan bahasa Inggris.',
      ),
    ],
  ),
  _ReleaseEntry(
    version: 'v1.2.0',
    date: '9 Des 2026',
    items: [
      (
        _ChangeKind.added,
        '3-Lapis Anti-Duplikat e-Statement PDF & Chronological Anchor Balance.',
      ),
      (
        _ChangeKind.added,
        'Kustomisasi penuh (bahasa ID/EN, 5 warna aksen, layout Home Bento, kategori custom), Patungan, dan Widget layar utama.',
      ),
    ],
  ),
];

/// Layar Riwayat Pembaruan (Changelog) kronologis dengan badge non-teknis.
class ChangelogScreen extends StatelessWidget {
  const ChangelogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Pembaruan')),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.screenPadding,
          8,
          AppTokens.screenPadding,
          32,
        ),
        itemCount: _releases.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppTokens.bentoGap),
        itemBuilder: (context, i) {
          final rel = _releases[i];
          return BentoCard(
            accent: i == 0 ? AppTokens.brandEmerald : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTokens.brandEmerald.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(
                          AppTokens.radiusPill,
                        ),
                      ),
                      child: Text(
                        rel.version,
                        style: AppTheme.mono(
                          const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTokens.brandEmerald,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      rel.date,
                      style: TextStyle(color: t.textMuted, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final (kind, text) in rel.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _KindBadge(kind: kind),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            text,
                            style: const TextStyle(fontSize: 13, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _KindBadge extends StatelessWidget {
  const _KindBadge({required this.kind});
  final _ChangeKind kind;

  @override
  Widget build(BuildContext context) {
    final (String label, Color color) = switch (kind) {
      _ChangeKind.added => ('Baru', AppTokens.brandEmerald),
      _ChangeKind.improved => ('Peningkatan', const Color(0xFF0EA5E9)),
      _ChangeKind.fixed => ('Perbaikan', AppTokens.semanticAmber),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
