import 'package:material_ui/material_ui.dart' hide Text;

import '../../shared/i18n/app_text.dart';

import 'package:flutter/services.dart';

import '../../core/state/akarsaku_ui_state.dart';
import '../../core/theme/akarsaku_theme.dart';
import '../../core/widgets/bento_card.dart';
import '../../core/theme/akar_icons.dart';

class AboutScreen extends StatefulWidget {
  final AkarSakuUiState state;

  const AboutScreen({super.key, required this.state});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  int _versionTapCount = 0;

  void _onVersionTap() {
    HapticFeedback.selectionClick();
    _versionTapCount++;
    if (_versionTapCount >= 5) {
      _versionTapCount = 0;
      _showDiagnostics();
    }
  }

  void _showDiagnostics() {
    final p = widget.state.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Diagnostics Sheet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: p.accent,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '• Cloud Sync: Connected (Firestore)',
              style: TextStyle(color: p.textPrimary, fontSize: 13),
            ),
            Text(
              '• FX Cache: Frankfurter API (24h TTL)',
              style: TextStyle(color: p.textPrimary, fontSize: 13),
            ),
            Text(
              '• PDF Parsers: 8 Bank ID (BCA, BRI, Mandiri, BNI, SeaBank, Superbank, Jenius, Jago)',
              style: TextStyle(color: p.textPrimary, fontSize: 13),
            ),
            Text(
              '• Privacy Processing: 100% On-Device PDF',
              style: TextStyle(
                color: AkarSemanticColors.safe,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.state.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.canvas,
        elevation: 0,
        title: Text(
          'Tentang AkarSaku',
          style: TextStyle(
            color: p.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        iconTheme: IconThemeData(color: p.textPrimary),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF10B981), Color(0xFF0B3C2D)],
                    ),
                  ),
                  child: const Icon(
                    AkarIcons.wallet,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'AkarSaku',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: _onVersionTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      'v1.8.0 (build 34)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          BentoCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Komitmen Privasi',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Seluruh e-statement PDF bank diproses 100% di perangkatmu. File PDF dan password tidak pernah diunggah ke server mana pun.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          BentoCard(
            palette: p,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dirancang & Dibangun oleh',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Akarcode Studio',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: p.textPrimary,
                  ),
                ),
                Text(
                  'akarcodestudio.vercel.app · f-root.is-a.dev',
                  style: TextStyle(fontSize: 12, color: p.accent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          BentoCard(
            palette: p,
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'AkarSaku',
              applicationVersion: '1.8.0',
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Lisensi Open-Source',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                Icon(AkarIcons.chevronRight, color: p.textSecondary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
