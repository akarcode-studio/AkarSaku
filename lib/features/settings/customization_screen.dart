import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_tokens.dart';
import '../../shared/data/default_categories.dart';
import '../../shared/models/category.dart';
import '../../shared/providers/customization_provider.dart';
import '../../shared/widgets/bento_card.dart';
import '../../shared/i18n/app_text.dart';
import '../../core/theme/akar_icons.dart';
import '../../core/theme/akarsaku_theme.dart';

/// Halaman Kustomisasi penuh: Bahasa (ID/EN), Warna Aksen & Kerapatan Kartu,
/// Tata Letak Home Bento, Target Rasio Budget, dan Kategori Custom User.
class CustomizationScreen extends ConsumerStatefulWidget {
  const CustomizationScreen({super.key});

  @override
  ConsumerState<CustomizationScreen> createState() =>
      _CustomizationScreenState();
}

class _CustomizationScreenState extends ConsumerState<CustomizationScreen> {
  final _catNameCtrl = TextEditingController();
  String _iconKey = 'tag';
  SpendingGroup _group = SpendingGroup.wants;

  @override
  void dispose() {
    _catNameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(customizationProvider);
    final notifier = ref.read(customizationProvider.notifier);
    final loc = c.locale;
    final t = context.tokens;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(loc, 'Kustomisasi & Kategori', 'Customization')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          // 1. Bahasa (ID / EN)
          BentoCard(
            title: tr(loc, 'Bahasa Aplikasi', 'App Language'),
            child: SegmentedButton<AppLocale>(
              showSelectedIcon: false,
              segments: [
                for (final l in AppLocale.values)
                  ButtonSegment(value: l, label: Text(l.label)),
              ],
              selected: {c.locale},
              onSelectionChanged: (v) {
                HapticFeedback.selectionClick();
                notifier.setLocale(v.first);
              },
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),

          // 1b. Theme Preset
          BentoCard(
            title: tr(loc, 'Preset Tampilan', 'Theme Preset'),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in AkarThemePreset.values)
                  ChoiceChip(
                    avatar: CircleAvatar(backgroundColor: p.accent, radius: 7),
                    label: Text(p.label),
                    selected: c.themePreset == p,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      notifier.setThemePreset(c.themePreset == p ? null : p);
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),

          // 2. Warna Aksen & Kerapatan Kartu
          BentoCard(
            title: tr(loc, 'Warna Aksen & Kerapatan', 'Accent Color & Density'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final a in AccentPalette.values)
                      ChoiceChip(
                        avatar: CircleAvatar(
                          backgroundColor: a.primary,
                          radius: 7,
                        ),
                        label: Text(a.label),
                        selected: c.accent == a,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          notifier.setAccent(a);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SegmentedButton<CardDensity>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: CardDensity.comfortable,
                      label: Text(tr(loc, 'Nyaman', 'Comfortable')),
                    ),
                    ButtonSegment(
                      value: CardDensity.compact,
                      label: Text(tr(loc, 'Ringkas', 'Compact')),
                    ),
                  ],
                  selected: {c.density},
                  onSelectionChanged: (v) {
                    HapticFeedback.selectionClick();
                    notifier.setDensity(v.first);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),

          // 3. Tata Letak Home Bento
          BentoCard(
            title: tr(loc, 'Kartu di Layar Hari Ini', 'Home Bento Cards'),
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(tr(loc, 'Kartu Terbaik', 'Best Card')),
                  value: c.homeLayout.showBestCard,
                  onChanged: (v) => notifier.updateHomeLayout(
                    c.homeLayout.copyWith(showBestCard: v),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(tr(loc, 'Tagihan Terdekat', 'Nearest Bill')),
                  value: c.homeLayout.showNearestBill,
                  onChanged: (v) => notifier.updateHomeLayout(
                    c.homeLayout.copyWith(showNearestBill: v),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(tr(loc, 'Ringkasan Bento 2×2', '2×2 Summary')),
                  value: c.homeLayout.showSummaryGrid,
                  onChanged: (v) => notifier.updateHomeLayout(
                    c.homeLayout.copyWith(showSummaryGrid: v),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(tr(loc, 'Nudge Harian', 'Daily Nudge')),
                  value: c.homeLayout.showNudge,
                  onChanged: (v) => notifier.updateHomeLayout(
                    c.homeLayout.copyWith(showNudge: v),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    tr(loc, 'Transaksi Terbaru', 'Recent Transactions'),
                  ),
                  value: c.homeLayout.showRecentTransactions,
                  onChanged: (v) => notifier.updateHomeLayout(
                    c.homeLayout.copyWith(showRecentTransactions: v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),

          // 4. Target Rasio Kebutuhan / Keinginan / Tabungan
          BentoCard(
            title: tr(
              loc,
              'Target Rasio Budget (Kebutuhan/Keinginan/Tabungan)',
              'Target Budget Ratio (Needs/Wants/Savings)',
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    for (final (n, w, s) in [
                      (50, 30, 20),
                      (60, 20, 20),
                      (70, 20, 10),
                      (50, 20, 30),
                    ])
                      ChoiceChip(
                        label: Text('$n / $w / $s'),
                        selected:
                            c.targetRatio.needsPct == n &&
                            c.targetRatio.wantsPct == w &&
                            c.targetRatio.savingsPct == s,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          notifier.setTargetRatio(
                            TargetBudgetRatio(
                              needsPct: n,
                              wantsPct: w,
                              savingsPct: s,
                            ),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Target aktif: ${c.targetRatio.needsPct}% Kebutuhan · '
                  '${c.targetRatio.wantsPct}% Keinginan · '
                  '${c.targetRatio.savingsPct}% Tabungan',
                  style: TextStyle(color: t.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.bentoGap),

          // 5. Kategori Custom User
          BentoCard(
            title: tr(loc, 'Kategori Custom Saya', 'My Custom Categories'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _catNameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    hintText: tr(
                      loc,
                      'Nama kategori baru (mis. Skincare, Sampingan)',
                      'New category name',
                    ),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (g, label) in [
                      (SpendingGroup.needs, tr(loc, 'Kebutuhan', 'Needs')),
                      (SpendingGroup.wants, tr(loc, 'Keinginan', 'Wants')),
                      (SpendingGroup.savings, tr(loc, 'Tabungan', 'Savings')),
                      (SpendingGroup.income, tr(loc, 'Pemasukan', 'Income')),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _group == g,
                        onSelected: (_) => setState(() => _group = g),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final e in customCategoryIconChoices.entries)
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _iconKey = e.key),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: _iconKey == e.key
                                ? c.accent.primary.withValues(alpha: 0.18)
                                : t.borderSubtle,
                            borderRadius: BorderRadius.circular(10),
                            border: _iconKey == e.key
                                ? Border.all(
                                    color: c.accent.primary,
                                    width: 1.5,
                                  )
                                : null,
                          ),
                          child: Icon(
                            e.value,
                            size: 18,
                            color: _iconKey == e.key
                                ? c.accent.primary
                                : t.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      final name = _catNameCtrl.text.trim();
                      if (name.isEmpty) return;
                      HapticFeedback.lightImpact();
                      notifier.addCustomCategory(
                        name: name,
                        iconKey: _iconKey,
                        group: _group,
                      );
                      _catNameCtrl.clear();
                    },
                    icon: const Icon(AkarIcons.add, size: 18),
                    label: Text(
                      tr(loc, 'Tambah Kategori Custom', 'Add Custom Category'),
                    ),
                  ),
                ),
                if (c.customCategories.isNotEmpty) ...[
                  const Divider(height: 20),
                  for (final item in c.customCategories)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(
                        customCategoryIconChoices[item.iconKey] ??
                            AkarIcons.catSell,
                        color: c.accent.primary,
                      ),
                      title: Text(
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        item.group.name,
                        style: TextStyle(color: t.textMuted, fontSize: 11),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          AkarIcons.delete,
                          size: 18,
                          color: AppTokens.semanticRose,
                        ),
                        onPressed: () => notifier.removeCustomCategory(item.id),
                      ),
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
