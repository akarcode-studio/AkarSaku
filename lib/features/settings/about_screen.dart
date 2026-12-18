import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/config/firebase_env.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/i18n/app_text.dart';
import '../../shared/providers/auth_providers.dart';
import '../../shared/providers/finance_providers.dart';
import '../../shared/widgets/bento_card.dart';
import '../wallet/domain/exchange_rate_service.dart';

/// Halaman Tentang AkarSaku + 5-Tap Diagnostics Easter Egg (SPEC.md §3.3).
class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key});

  static const appVersion = 'v1.6.0 (build 8)';

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  int _versionTaps = 0;

  void _onVersionTap() {
    HapticFeedback.selectionClick();
    _versionTaps++;
    if (_versionTaps >= 5) {
      _versionTaps = 0;
      _showDiagnosticsSheet();
    }
  }

  void _showDiagnosticsSheet() {
    final firebaseOn = ref.read(firebaseEnabledProvider);
    final finance = ref.read(financeProvider);
    final syncErr = ref.read(financeProvider.notifier).lastSyncError;
    final fx = ref.read(exchangeRateProvider);
    final t = context.tokens;

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: t.bgCard,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTokens.radiusHero),
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.terminal_rounded,
                    color: AppTokens.brandEmerald,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Diagnostics',
                    style: AppTheme.mono(
                      const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _DiagRow(label: 'Versi Build', value: AboutScreen.appVersion),
              _DiagRow(
                label: 'Firestore DB',
                value: firebaseOn
                    ? '${FirebaseEnv.firestoreDatabase} (${syncErr == null ? 'OK' : 'ERR'})'
                    : 'Local Test Mode',
              ),
              _DiagRow(
                label: 'Rekening / Mutasi',
                value:
                    '${finance.accounts.length} akun · ${finance.transactions.length} tx',
              ),
              const _DiagRow(
                label: 'Penyimpanan Uang',
                value: 'int minor unit · tabular-nums',
              ),
              _DiagRow(
                label: 'Kurs Frankfurter',
                value: fx.lastUpdatedAt == null
                    ? 'Default cache'
                    : '${fx.lastUpdatedAt!.day}/${fx.lastUpdatedAt!.month} '
                          '${fx.lastUpdatedAt!.hour.toString().padLeft(2, '0')}:'
                          '${fx.lastUpdatedAt!.minute.toString().padLeft(2, '0')}',
              ),
              const _DiagRow(
                label: 'Parser Bank (8)',
                value:
                    'BCA, BRI, Mandiri, BNI, Jago, SeaBank, Superbank, Jenius',
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang AkarSaku')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.screenPadding,
          12,
          AppTokens.screenPadding,
          32,
        ),
        children: [
          BentoCard(
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppTokens.brandEmerald.withValues(alpha: 0.22),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    'assets/icon/akarsaku_icon.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: AppTokens.brandDeep,
                      child: Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'AkarSaku',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tahu. Atur. Tabung.',
                  style: TextStyle(color: t.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 12),
                InkWell(
                  key: const Key('about-version-pill'),
                  borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                  onTap: _onVersionTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: t.bgNested,
                      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                      border: Border.all(color: t.borderSubtle),
                    ),
                    child: Text(
                      AboutScreen.appVersion,
                      style: AppTheme.mono(
                        const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),
          BentoCard(
            title: 'Komitmen Privasi On-Device',
            child: Text(
              'Seluruh pembacaan & dekripsi password e-statement PDF diproses 100% langsung di perangkatmu. Password PDF tidak pernah disimpan ke database maupun log. Data keuanganmu di cloud terisolasi khusus untuk akunmu.',
              style: TextStyle(color: t.textMuted, fontSize: 13, height: 1.5),
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),
          BentoCard(
            title: 'Ekosistem & Kredit',
            child: Column(
              children: [
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.code_rounded),
                  title: const Text('Akarcode Studio'),
                  subtitle: Text(
                    'akarcodestudio.vercel.app · f-root.is-a.dev',
                    style: AppTheme.mono(
                      TextStyle(color: t.textMuted, fontSize: 11.5),
                    ),
                  ),
                ),
                const Divider(height: 8),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.article_outlined),
                  title: const Text('Lisensi Open-Source'),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'AkarSaku',
                    applicationVersion: AboutScreen.appVersion,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DiagRow extends StatelessWidget {
  const _DiagRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(color: t.textMuted, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTheme.mono(
                const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
