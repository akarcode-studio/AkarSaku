import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/i18n/app_text.dart';

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/bento_card.dart';

class ChangelogScreen extends StatelessWidget {
  final AkarSakuUiState state;

  const ChangelogScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final p = state.palette;

    final entries = const [
      {
        'ver': 'v1.8.0',
        'date': 'Desember 2026',
        'items': [
          {
            'tag': 'Baru',
            'text': 'Edit Tagihan langsung di halaman Komitmen & tombol Reset khusus owner.',
          },
          {
            'tag': 'Baru',
            'text': 'Parser e-statement SeaBank, input No. Rekening auto-match PDF, & kelola Kantong Jago.',
          },
          {
            'tag': 'Baru',
            'text': 'Bedah Pengeluaran real-time (donut chart, cashflow, top 5) + auto-kategori & auto-learn.',
          },
          {
            'tag': 'Peningkatan',
            'text': 'Format input nominal Rupiah real-time, tambah kategori custom, & halaman penuh Riwayat Mutasi.',
          },
          {
            'tag': 'Perbaikan',
            'text': 'Cocokkan Saldo & pengaturan tampilan tersinkron ke cloud, indikator Online/Offline, serta sinkron nama Google otomatis.',
          },
        ],
      },
      {
        'ver': 'v1.6.0',
        'date': 'Desember 2026',
        'items': [
          {
            'tag': 'Baru',
            'text': 'Dialog Password PDF on-device untuk e-statement terkunci.',
          },
          {
            'tag': 'Baru',
            'text': 'Mode Defisit aman (tanpa angka minus) & Global Search Transaksi.',
          },
          {
            'tag': 'Peningkatan',
            'text': 'Menu Changelog, About, serta 5-tap Diagnostics Sheet.',
          },
        ],
      },
      {
        'ver': 'v1.5.0',
        'date': 'November 2026',
        'items': [
          {
            'tag': 'Peningkatan',
            'text':
                'Apple Wallet Vertical Stack 60/120fps & iOS Sheet Scale-Back.',
          },
          {
            'tag': 'Baru',
            'text': 'Halaman Profil Pengguna, Edit Foto, 5 Aksen, & 4 Latar Ambien.',
          },
        ],
      },
      {
        'ver': 'v1.4.0',
        'date': 'Oktober 2026',
        'items': [
          {
            'tag': 'Perbaikan',
            'text': 'Penguncian warna semantik agar tidak bentrok dengan warna aksen.',
          },
          {
            'tag': 'Baru',
            'text': 'Review by Exception pada Staging Review Impor PDF.',
          },
        ],
      },
    ];

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        elevation: 0,
        title: Text(
          'Riwayat Pembaruan',
          style: TextStyle(
            color: p.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        iconTheme: IconThemeData(color: p.textPrimary),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final entry = entries[i];
          final items = entry['items'] as List<Map<String, String>>;
          return BentoCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      entry['ver'] as String,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: p.accent,
                      ),
                    ),
                    Text(
                      entry['date'] as String,
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...items.map((it) {
                  final tag = it['tag']!;
                  final col = tag == 'Baru'
                      ? AkarSemanticColors.safe
                      : (tag == 'Peningkatan'
                            ? p.accent
                            : AkarSemanticColors.warning);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: col.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            tag,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: col,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            it['text']!,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: p.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}
