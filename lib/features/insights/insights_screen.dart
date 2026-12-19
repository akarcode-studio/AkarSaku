import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/i18n/app_text.dart';

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/bento_card.dart';
import '../../core/widgets/formatters.dart';

class InsightsScreen extends StatelessWidget {
  final AkarSakuUiState state;

  const InsightsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final p = state.palette;
    final annualLatte = 4200000;
    final savedPerYear = (annualLatte * (state.cuttingPercent / 100)).round();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.of(context).padding.top + 14,
        16,
        116,
      ),
      children: [
        Text(
          'Bedah Pengeluaran',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 14),

        // Rasio 50 / 30 / 20
        BentoCard(
          palette: p,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'RASIO BULAN INI (KEBUTUHAN · KEINGINAN · TABUNGAN)',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 52,
                      child: Container(
                        height: 12,
                        color: AkarSemanticColors.safe,
                      ),
                    ),
                    Expanded(
                      flex: 28,
                      child: Container(
                        height: 12,
                        color: AkarSemanticColors.warning,
                      ),
                    ),
                    Expanded(
                      flex: 20,
                      child: Container(height: 12, color: p.accent),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Kebutuhan 52%',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: p.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Keinginan 28%',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AkarSemanticColors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Tabungan 20%',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: p.accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Bedah Kebocoran + Slider Pemangkasan
        BentoCard(
          palette: p,
          borderColor: AkarSemanticColors.danger.withValues(alpha: 0.30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: AkarSemanticColors.danger,
                    size: 18,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'LATTE FACTOR TERDETEKSI',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: AkarSemanticColors.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Kopi & Jajan Sore (14x bulan ini)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Setara ${AkarFormat.rupiah(annualLatte, masked: state.privacyMode)}/tahun · 38 jam kerja.',
                style: TextStyle(fontSize: 12.5, color: p.textSecondary),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Skenario Pangkas:',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                  Text(
                    '${state.cuttingPercent}% (+${AkarFormat.rupiah(savedPerYear, masked: state.privacyMode)}/thn)',
                    style: AkarFormat.tabularStyle.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AkarSemanticColors.safe,
                    ),
                  ),
                ],
              ),
              Slider(
                value: state.cuttingPercent.toDouble(),
                min: 10,
                max: 70,
                divisions: 6,
                activeColor: AkarSemanticColors.safe,
                onChanged: (v) => state.updateCuttingPercent(v.round()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Laporan PDF & CSV
        BentoCard(
          palette: p,
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Menyiapkan Laporan PDF Bulanan (Desember 2026)...',
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.picture_as_pdf_rounded, color: p.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Laporan PDF Bulanan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      'Siap cetak, bagikan, atau ekspor CSV',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textSecondary),
            ],
          ),
        ),
      ],
    );
  }
}
