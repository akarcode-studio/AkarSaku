import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../providers/privacy_mode_provider.dart';
import '../i18n/app_text.dart';

/// Kerangka layar tab: judul besar, tombol Privacy Mode 1-tap & Pengaturan,
/// konten scroll dengan padding bawah untuk nav kapsul.
class TabScreen extends ConsumerWidget {
  const TabScreen({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final privacy = ref.watch(privacyModeProvider);
    final t = context.tokens;
    final overlay = AppTheme.overlayStyleFor(Theme.of(context).brightness);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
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
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: t.textMuted),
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
                      key: const Key('privacy-toggle'),
                      tooltip: privacy
                          ? 'Tampilkan nominal'
                          : 'Sembunyikan nominal',
                      onPressed: () =>
                          ref.read(privacyModeProvider.notifier).toggle(),
                      icon: Icon(
                        privacy
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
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
    );
  }
}
