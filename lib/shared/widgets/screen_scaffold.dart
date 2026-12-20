import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../features/wallet/domain/exchange_rate_service.dart';
import '../providers/auth_providers.dart';
import '../providers/finance_providers.dart';
import '../providers/privacy_mode_provider.dart';
import '../i18n/app_text.dart';
import '../../core/theme/akar_icons.dart';

/// Kerangka layar tab: judul besar, indikator status sync cloud,
/// pull-to-refresh, tombol Privacy Mode 1-tap & Pengaturan,
/// konten scroll dengan padding bawah untuk nav kapsul.
class TabScreen extends ConsumerWidget {
  const TabScreen({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.onRefresh,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final privacy = ref.watch(privacyModeProvider);
    final firebaseOn = ref.watch(firebaseEnabledProvider);
    final finance = ref.watch(financeProvider);
    final syncErr = ref.read(financeProvider.notifier).lastSyncError;
    final t = context.tokens;
    final overlay = AppTheme.overlayStyleFor(Theme.of(context).brightness);

    Future<void> handleRefresh() async {
      HapticFeedback.lightImpact();
      if (onRefresh != null) {
        await onRefresh!();
        return;
      }
      await ref.read(exchangeRateProvider.notifier).refreshIfNeeded();
      await Future<void>.delayed(const Duration(milliseconds: 220));
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: Theme.of(context).colorScheme.primary,
          onRefresh: handleRefresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.screenPadding,
                  12,
                  8,
                  8,
                ),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (subtitle != null || firebaseOn)
                              Row(
                                children: [
                                  if (subtitle != null)
                                    Flexible(
                                      child: Text(
                                        subtitle!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(color: t.textMuted),
                                      ),
                                    ),
                                  if (firebaseOn) ...[
                                    if (subtitle != null)
                                      const SizedBox(width: 8),
                                    _SyncStatusPill(
                                      isLoaded: finance.isLoaded,
                                      hasError: syncErr != null,
                                    ),
                                  ],
                                ],
                              ),
                            Text(
                              title,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const Key('global-search-btn'),
                        tooltip: context.str('Cari transaksi'),
                        onPressed: () => context.push('/mutasi'),
                        icon: const Icon(AkarIcons.search),
                      ),
                      IconButton(
                        key: const Key('privacy-toggle'),
                        tooltip: privacy
                            ? context.str('Tampilkan nominal')
                            : context.str('Sembunyikan nominal'),
                        onPressed: () =>
                            ref.read(privacyModeProvider.notifier).toggle(),
                        icon: Icon(
                          privacy
                              ? AkarIcons.eyeOff
                              : AkarIcons.eye,
                        ),
                      ),
                      IconButton(
                        tooltip: context.str('Profil'),
                        onPressed: () => context.push('/profil'),
                        icon: const Icon(Icons.person_outline_rounded),
                      ),
                      IconButton(
                        tooltip: context.str('Pengaturan'),
                        onPressed: () => context.push('/pengaturan'),
                        icon: const Icon(Icons.settings_outlined),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.screenPadding,
                  4,
                  AppTokens.screenPadding,
                  120,
                ),
                sliver: SliverList.separated(
                  itemCount: children.length,
                  itemBuilder: (_, i) => children[i],
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppTokens.bentoGap),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncStatusPill extends StatelessWidget {
  const _SyncStatusPill({required this.isLoaded, required this.hasError});
  final bool isLoaded;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final (Color dot, String label) = !isLoaded
        ? (AppTokens.semanticAmber, 'Menyinkronkan...')
        : hasError
        ? (AppTokens.semanticAmber, 'Offline · tersimpan lokal')
        : (AppTokens.brandEmerald, 'Tersinkron');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: dot.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: dot,
            ),
          ),
        ],
      ),
    );
  }
}
