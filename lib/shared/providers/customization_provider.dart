import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/akarsaku_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../data/default_categories.dart';
import '../models/category.dart';
import 'preferences_provider.dart';
import '../../core/theme/akar_icons.dart';

enum AppLocale {
  id('Bahasa Indonesia'),
  en('English');

  const AppLocale(this.label);
  final String label;
}

/// Helper terjemahan cepat ID / EN.
String tr(AppLocale locale, String idText, String enText) =>
    locale == AppLocale.en ? enText : idText;

enum AccentPalette {
  emerald('Emerald', AppTokens.brandEmerald, AppTokens.brandDeep, Colors.white),
  mint('Mint', Color(0xFF20D4BF), AppTokens.brandDeep, Color(0xFF07281E)),
  sapphire('Ocean', Color(0xFF0EA5E9), Color(0xFF1E3A8A), Colors.white),
  violet('Indigo', Color(0xFF6366F1), Color(0xFF312E81), Colors.white),
  amber('Amber', Color(0xFFF59E0B), Color(0xFF78350F), Color(0xFF07281E)),
  rose('Rose', Color(0xFFF43F5E), Color(0xFF881337), Colors.white);

  const AccentPalette(this.label, this.primary, this.deep, this.onPrimary);
  final String label;
  final Color primary;
  final Color deep;

  /// Smart Contrast: teks gelap `#07281E` di atas tombol Mint/Amber, putih di atas lainnya.
  final Color onPrimary;
}

enum CardDensity {
  comfortable('Nyaman'),
  compact('Ringkas');

  const CardDensity(this.label);
  final String label;
}

@immutable
class CustomCategoryItem {
  const CustomCategoryItem({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.group,
  });

  final String id;
  final String name;
  final String iconKey;
  final SpendingGroup group;

  Category toCategory() => Category(
    id: id,
    name: name,
    icon: (customCategoryIconChoices[iconKey] ?? AkarIcons.catSell).codePoint,
    group: group,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'iconKey': iconKey,
    'group': group.name,
  };

  factory CustomCategoryItem.fromJson(Map<String, dynamic> m) =>
      CustomCategoryItem(
        id: m['id'] as String,
        name: m['name'] as String,
        iconKey: (m['iconKey'] as String?) ?? 'tag',
        group: SpendingGroup.values.firstWhere(
          (g) => g.name == m['group'],
          orElse: () => SpendingGroup.wants,
        ),
      );
}

@immutable
class HomeBentoLayout {
  const HomeBentoLayout({
    this.showBestCard = true,
    this.showNearestBill = true,
    this.showSummaryGrid = true,
    this.showNudge = true,
    this.showRecentTransactions = true,
  });

  final bool showBestCard;
  final bool showNearestBill;
  final bool showSummaryGrid;
  final bool showNudge;
  final bool showRecentTransactions;

  HomeBentoLayout copyWith({
    bool? showBestCard,
    bool? showNearestBill,
    bool? showSummaryGrid,
    bool? showNudge,
    bool? showRecentTransactions,
  }) => HomeBentoLayout(
    showBestCard: showBestCard ?? this.showBestCard,
    showNearestBill: showNearestBill ?? this.showNearestBill,
    showSummaryGrid: showSummaryGrid ?? this.showSummaryGrid,
    showNudge: showNudge ?? this.showNudge,
    showRecentTransactions:
        showRecentTransactions ?? this.showRecentTransactions,
  );

  Map<String, Object?> toJson() => {
    'showBestCard': showBestCard,
    'showNearestBill': showNearestBill,
    'showSummaryGrid': showSummaryGrid,
    'showNudge': showNudge,
    'showRecentTransactions': showRecentTransactions,
  };

  factory HomeBentoLayout.fromJson(Map<String, dynamic> m) => HomeBentoLayout(
    showBestCard: (m['showBestCard'] as bool?) ?? true,
    showNearestBill: (m['showNearestBill'] as bool?) ?? true,
    showSummaryGrid: (m['showSummaryGrid'] as bool?) ?? true,
    showNudge: (m['showNudge'] as bool?) ?? true,
    showRecentTransactions: (m['showRecentTransactions'] as bool?) ?? true,
  );
}

@immutable
class TargetBudgetRatio {
  const TargetBudgetRatio({
    this.needsPct = 50,
    this.wantsPct = 30,
    this.savingsPct = 20,
  });

  final int needsPct;
  final int wantsPct;
  final int savingsPct;

  Map<String, Object?> toJson() => {
    'needsPct': needsPct,
    'wantsPct': wantsPct,
    'savingsPct': savingsPct,
  };

  factory TargetBudgetRatio.fromJson(Map<String, dynamic> m) =>
      TargetBudgetRatio(
        needsPct: (m['needsPct'] as num?)?.round() ?? 50,
        wantsPct: (m['wantsPct'] as num?)?.round() ?? 30,
        savingsPct: (m['savingsPct'] as num?)?.round() ?? 20,
      );
}

@immutable
class CustomizationState {
  const CustomizationState({
    this.locale = AppLocale.id,
    this.accent = AccentPalette.emerald,
    this.density = CardDensity.comfortable,
    this.homeLayout = const HomeBentoLayout(),
    this.targetRatio = const TargetBudgetRatio(),
    this.customCategories = const [],
    this.themePreset,
  });

  final AppLocale locale;
  final AccentPalette accent;
  final CardDensity density;
  final HomeBentoLayout homeLayout;
  final TargetBudgetRatio targetRatio;
  final List<CustomCategoryItem> customCategories;
  /// null = gunakan warna dinamis (accent + dark/light), non-null = preset siap pakai.
  final AkarThemePreset? themePreset;

  CustomizationState copyWith({
    AppLocale? locale,
    AccentPalette? accent,
    CardDensity? density,
    HomeBentoLayout? homeLayout,
    TargetBudgetRatio? targetRatio,
    List<CustomCategoryItem>? customCategories,
    AkarThemePreset? themePreset,
    bool clearPreset = false,
  }) => CustomizationState(
    locale: locale ?? this.locale,
    accent: accent ?? this.accent,
    density: density ?? this.density,
    homeLayout: homeLayout ?? this.homeLayout,
    targetRatio: targetRatio ?? this.targetRatio,
    customCategories: customCategories ?? this.customCategories,
    themePreset: clearPreset ? null : (themePreset ?? this.themePreset),
  );
}

const _kCustomizationKey = 'akarsaku_customizations_v1';

final customizationProvider =
    NotifierProvider<CustomizationNotifier, CustomizationState>(
      CustomizationNotifier.new,
    );

class CustomizationNotifier extends Notifier<CustomizationState> {
  @override
  CustomizationState build() {
    final raw = ref
        .watch(sharedPreferencesProvider)
        .getString(_kCustomizationKey);
    try {
      if (raw != null && raw.isNotEmpty) {
        final decoded = _decode(raw);
        _syncRegistry(decoded.customCategories);
        return decoded;
      }
    } catch (_) {}
    syncCustomCategoriesRegistry(const [], const {});
    return const CustomizationState();
  }

  CustomizationState _decode(String raw) {
    final m = jsonDecode(raw) as Map<String, dynamic>;
    final custom = [
      for (final item in (m['customCategories'] as List?) ?? const [])
        CustomCategoryItem.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    return CustomizationState(
      locale: AppLocale.values.firstWhere(
        (l) => l.name == m['locale'],
        orElse: () => AppLocale.id,
      ),
      accent: AccentPalette.values.firstWhere(
        (a) => a.name == m['accent'],
        orElse: () => AccentPalette.emerald,
      ),
      density: CardDensity.values.firstWhere(
        (d) => d.name == m['density'],
        orElse: () => CardDensity.comfortable,
      ),
      homeLayout: m['homeLayout'] is Map
          ? HomeBentoLayout.fromJson(
              Map<String, dynamic>.from(m['homeLayout'] as Map),
            )
          : const HomeBentoLayout(),
      targetRatio: m['targetRatio'] is Map
          ? TargetBudgetRatio.fromJson(
              Map<String, dynamic>.from(m['targetRatio'] as Map),
            )
          : const TargetBudgetRatio(),
      customCategories: custom,
      themePreset: AkarThemePreset.values
          .cast<AkarThemePreset?>()
          .firstWhere(
            (p) => p?.name == m['themePreset'],
            orElse: () => null,
          ),
    );
  }

  String _encode(CustomizationState s) => jsonEncode({
    'locale': s.locale.name,
    'accent': s.accent.name,
    'density': s.density.name,
    'homeLayout': s.homeLayout.toJson(),
    'targetRatio': s.targetRatio.toJson(),
    'customCategories': [for (final c in s.customCategories) c.toJson()],
    if (s.themePreset != null) 'themePreset': s.themePreset!.name,
  });

  /// JSON pengaturan saat ini (untuk sinkronisasi lintas perangkat).
  String get json => _encode(state);

  /// Terapkan pengaturan dari perangkat lain; JSON rusak diabaikan.
  Future<void> applyRemote(String raw) async {
    final CustomizationState next;
    try {
      next = _decode(raw);
    } catch (_) {
      return;
    }
    await _save(next);
  }

  void _syncRegistry(List<CustomCategoryItem> custom) {
    syncCustomCategoriesRegistry(
      [for (final c in custom) c.toCategory()],
      {for (final c in custom) c.id: c.iconKey},
    );
  }

  Future<void> _save(CustomizationState next) async {
    _syncRegistry(next.customCategories);
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_kCustomizationKey, _encode(next));
  }

  Future<void> setLocale(AppLocale locale) =>
      _save(state.copyWith(locale: locale));

  Future<void> setAccent(AccentPalette accent) =>
      _save(state.copyWith(accent: accent));

  Future<void> setDensity(CardDensity density) =>
      _save(state.copyWith(density: density));

  Future<void> setThemePreset(AkarThemePreset? preset) =>
      preset == null
          ? _save(state.copyWith(clearPreset: true))
          : _save(state.copyWith(themePreset: preset));

  Future<void> updateHomeLayout(HomeBentoLayout layout) =>
      _save(state.copyWith(homeLayout: layout));

  Future<void> setTargetRatio(TargetBudgetRatio ratio) =>
      _save(state.copyWith(targetRatio: ratio));

  Future<void> addCustomCategory({
    required String name,
    required String iconKey,
    required SpendingGroup group,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final id = 'custom_${DateTime.now().microsecondsSinceEpoch}';
    final item = CustomCategoryItem(
      id: id,
      name: trimmed,
      iconKey: iconKey,
      group: group,
    );
    await _save(
      state.copyWith(customCategories: [...state.customCategories, item]),
    );
  }

  Future<void> removeCustomCategory(String id) async {
    await _save(
      state.copyWith(
        customCategories: [
          for (final c in state.customCategories)
            if (c.id != id) c,
        ],
      ),
    );
  }
}
