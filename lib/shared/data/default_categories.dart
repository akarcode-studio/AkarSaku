import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../../core/theme/akar_icons.dart';

final List<Category> defaultCategories = [
  // ── Pengeluaran: Kebutuhan (Needs) ──
  Category(
    id: 'food',
    name: 'Makan',
    icon: AkarIcons.catFood.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'groceries',
    name: 'Groceries',
    icon: AkarIcons.catGrocery.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'transport',
    name: 'Transport',
    icon: AkarIcons.catTransport.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'fuel',
    name: 'Bensin & Parkir',
    icon: AkarIcons.catFuel.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'bills',
    name: 'Tagihan',
    icon: AkarIcons.receipt.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'internet',
    name: 'Pulsa & Internet',
    icon: AkarIcons.online.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'housing',
    name: 'Kos & Rumah',
    icon: AkarIcons.home.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'health',
    name: 'Kesehatan',
    icon: AkarIcons.catCharity.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'education',
    name: 'Pendidikan',
    icon: AkarIcons.catEducation.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'family',
    name: 'Keluarga',
    icon: Icons.family_restroom_rounded.codePoint,
    group: SpendingGroup.needs,
  ),

  // ── Pengeluaran: Keinginan (Wants) ──
  Category(
    id: 'coffee',
    name: 'Kopi & Jajan',
    icon: AkarIcons.catCafe.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'shopping',
    name: 'Belanja',
    icon: AkarIcons.catShopping.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'entertainment',
    name: 'Hiburan',
    icon: AkarIcons.catEntertainment.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'subscription',
    name: 'Langganan',
    icon: AkarIcons.subscription.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'personal_care',
    name: 'Perawatan Diri',
    icon: AkarIcons.catSpa.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'hobby',
    name: 'Olahraga & Hobi',
    icon: Icons.fitness_center_rounded.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'travel',
    name: 'Liburan & Travel',
    icon: AkarIcons.catTravel.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'gift',
    name: 'Hadiah & Donasi',
    icon: AkarIcons.catCharity.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'pets',
    name: 'Hewan Peliharaan',
    icon: AkarIcons.catPet.codePoint,
    group: SpendingGroup.wants,
  ),

  // ── Tabungan & Lainnya ──
  Category(
    id: 'savings',
    name: 'Tabungan',
    icon: AkarIcons.savings.codePoint,
    group: SpendingGroup.savings,
  ),
  Category(
    id: 'other',
    name: 'Lainnya',
    icon: AkarIcons.more.codePoint,
    group: SpendingGroup.wants,
  ),

  // ── Pemasukan (Income) ──
  Category(
    id: 'salary',
    name: 'Gaji',
    icon: AkarIcons.money.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'bonus',
    name: 'Bonus & THR',
    icon: AkarIcons.catGift.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'freelance',
    name: 'Freelance',
    icon: Icons.laptop_mac_rounded.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'business',
    name: 'Bisnis',
    icon: AkarIcons.catShopping.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'investment_return',
    name: 'Dividen & Bunga',
    icon: AkarIcons.arrowTrend.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'cashback',
    name: 'Cashback & Refund',
    icon: AkarIcons.catReward.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'other_income',
    name: 'Pemasukan Lain',
    icon: AkarIcons.arrowExpense.codePoint,
    group: SpendingGroup.income,
  ),

  // ── Transfer ──
  Category(
    id: 'transfer',
    name: 'Transfer Sendiri',
    icon: AkarIcons.arrowSwap.codePoint,
    group: SpendingGroup.transfer,
  ),
];

/// Kategori buatan user (di-load saat startup & diperbarui lewat CustomizationNotifier).
final List<Category> _customCategories = [];
final Map<String, String> _customIconKeys = {};

void syncCustomCategoriesRegistry(
  List<Category> custom,
  Map<String, String> iconKeys,
) {
  _customCategories
    ..clear()
    ..addAll(custom);
  _customIconKeys
    ..clear()
    ..addAll(iconKeys);
}

List<Category> get allCategories => [
  ...defaultCategories,
  ..._customCategories,
];

/// Daftar ID seluruh kategori pengeluaran (bawaan + custom user).
List<String> get expenseCategoryIds => [
  for (final c in allCategories)
    if (c.group != SpendingGroup.income && c.group != SpendingGroup.transfer)
      c.id,
];

/// Daftar ID seluruh kategori pemasukan (bawaan + custom user).
List<String> get incomeCategoryIds => [
  for (final c in allCategories)
    if (c.group == SpendingGroup.income) c.id,
];

Category categoryById(String id) => allCategories.firstWhere(
  (c) => c.id == id,
  orElse: () => defaultCategories.firstWhere((c) => c.id == 'other'),
);

/// Pilihan ikon konstan untuk kategori custom user (aman dari tree-shaking).
const Map<String, IconData> customCategoryIconChoices = {
  'tag': AkarIcons.catSell,
  'coffee': AkarIcons.catCafe,
  'cart': Icons.shopping_cart_rounded,
  'car': AkarIcons.catTransport,
  'home': AkarIcons.home,
  'heart': AkarIcons.catCharity,
  'book': Icons.menu_book_rounded,
  'star': Icons.star_rounded,
  'game': Icons.sports_esports_rounded,
  'work': Icons.work_rounded,
  'child': Icons.child_care_rounded,
  'build': Icons.build_rounded,
};

/// Ikon konstan per kategori (hindari IconData dinamis → tree-shaking aman).
IconData categoryIcon(String id) {
  final customKey = _customIconKeys[id];
  if (customKey != null && customCategoryIconChoices.containsKey(customKey)) {
    return customCategoryIconChoices[customKey]!;
  }
  return switch (id) {
    'food' => AkarIcons.catFood,
    'groceries' => AkarIcons.catGrocery,
    'transport' => AkarIcons.catTransport,
    'fuel' => AkarIcons.catFuel,
    'bills' => AkarIcons.receipt,
    'internet' => AkarIcons.online,
    'housing' => AkarIcons.home,
    'health' => AkarIcons.catCharity,
    'education' => AkarIcons.catEducation,
    'family' => Icons.family_restroom_rounded,
    'coffee' => AkarIcons.catCafe,
    'shopping' => AkarIcons.catShopping,
    'entertainment' => AkarIcons.catEntertainment,
    'subscription' => AkarIcons.subscription,
    'personal_care' => AkarIcons.catSpa,
    'hobby' => Icons.fitness_center_rounded,
    'travel' => AkarIcons.catTravel,
    'gift' => AkarIcons.catCharity,
    'pets' => AkarIcons.catPet,
    'savings' => AkarIcons.savings,
    'salary' => AkarIcons.money,
    'bonus' => AkarIcons.catGift,
    'freelance' => Icons.laptop_mac_rounded,
    'business' => AkarIcons.catShopping,
    'investment_return' => AkarIcons.arrowTrend,
    'cashback' => AkarIcons.catReward,
    'other_income' => AkarIcons.arrowExpense,
    'transfer' => AkarIcons.arrowSwap,
    _ => AkarIcons.more,
  };
}
