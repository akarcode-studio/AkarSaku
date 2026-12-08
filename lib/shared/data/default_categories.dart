import 'package:material_ui/material_ui.dart';

import '../models/category.dart';

final List<Category> defaultCategories = [
  // ── Pengeluaran: Kebutuhan (Needs) ──
  Category(
    id: 'food',
    name: 'Makan',
    icon: Icons.restaurant_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'groceries',
    name: 'Groceries',
    icon: Icons.local_grocery_store_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'transport',
    name: 'Transport',
    icon: Icons.directions_car_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'fuel',
    name: 'Bensin & Parkir',
    icon: Icons.local_gas_station_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'bills',
    name: 'Tagihan',
    icon: Icons.receipt_long_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'internet',
    name: 'Pulsa & Internet',
    icon: Icons.wifi_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'housing',
    name: 'Kos & Rumah',
    icon: Icons.home_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'health',
    name: 'Kesehatan',
    icon: Icons.favorite_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'education',
    name: 'Pendidikan',
    icon: Icons.school_rounded.codePoint,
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
    icon: Icons.local_cafe_rounded.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'shopping',
    name: 'Belanja',
    icon: Icons.shopping_bag_rounded.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'entertainment',
    name: 'Hiburan',
    icon: Icons.movie_rounded.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'subscription',
    name: 'Langganan',
    icon: Icons.subscriptions_rounded.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'personal_care',
    name: 'Perawatan Diri',
    icon: Icons.spa_rounded.codePoint,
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
    icon: Icons.flight_rounded.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'gift',
    name: 'Hadiah & Donasi',
    icon: Icons.volunteer_activism_rounded.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'pets',
    name: 'Hewan Peliharaan',
    icon: Icons.pets_rounded.codePoint,
    group: SpendingGroup.wants,
  ),

  // ── Tabungan & Lainnya ──
  Category(
    id: 'savings',
    name: 'Tabungan',
    icon: Icons.savings_rounded.codePoint,
    group: SpendingGroup.savings,
  ),
  Category(
    id: 'other',
    name: 'Lainnya',
    icon: Icons.more_horiz_rounded.codePoint,
    group: SpendingGroup.wants,
  ),

  // ── Pemasukan (Income) ──
  Category(
    id: 'salary',
    name: 'Gaji',
    icon: Icons.payments_rounded.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'bonus',
    name: 'Bonus & THR',
    icon: Icons.card_giftcard_rounded.codePoint,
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
    icon: Icons.storefront_rounded.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'investment_return',
    name: 'Dividen & Bunga',
    icon: Icons.trending_up_rounded.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'cashback',
    name: 'Cashback & Refund',
    icon: Icons.redeem_rounded.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'other_income',
    name: 'Pemasukan Lain',
    icon: Icons.south_west_rounded.codePoint,
    group: SpendingGroup.income,
  ),

  // ── Transfer ──
  Category(
    id: 'transfer',
    name: 'Transfer Sendiri',
    icon: Icons.swap_horiz_rounded.codePoint,
    group: SpendingGroup.transfer,
  ),
];

/// Daftar ID seluruh kategori pengeluaran.
final List<String> expenseCategoryIds = [
  for (final c in defaultCategories)
    if (c.group != SpendingGroup.income && c.group != SpendingGroup.transfer)
      c.id,
];

/// Daftar ID seluruh kategori pemasukan.
final List<String> incomeCategoryIds = [
  for (final c in defaultCategories)
    if (c.group == SpendingGroup.income) c.id,
];

Category categoryById(String id) => defaultCategories.firstWhere(
  (c) => c.id == id,
  orElse: () => defaultCategories.firstWhere((c) => c.id == 'other'),
);

/// Ikon konstan per kategori (hindari IconData dinamis → tree-shaking aman).
IconData categoryIcon(String id) => switch (id) {
  'food' => Icons.restaurant_rounded,
  'groceries' => Icons.local_grocery_store_rounded,
  'transport' => Icons.directions_car_rounded,
  'fuel' => Icons.local_gas_station_rounded,
  'bills' => Icons.receipt_long_rounded,
  'internet' => Icons.wifi_rounded,
  'housing' => Icons.home_rounded,
  'health' => Icons.favorite_rounded,
  'education' => Icons.school_rounded,
  'family' => Icons.family_restroom_rounded,
  'coffee' => Icons.local_cafe_rounded,
  'shopping' => Icons.shopping_bag_rounded,
  'entertainment' => Icons.movie_rounded,
  'subscription' => Icons.subscriptions_rounded,
  'personal_care' => Icons.spa_rounded,
  'hobby' => Icons.fitness_center_rounded,
  'travel' => Icons.flight_rounded,
  'gift' => Icons.volunteer_activism_rounded,
  'pets' => Icons.pets_rounded,
  'savings' => Icons.savings_rounded,
  'salary' => Icons.payments_rounded,
  'bonus' => Icons.card_giftcard_rounded,
  'freelance' => Icons.laptop_mac_rounded,
  'business' => Icons.storefront_rounded,
  'investment_return' => Icons.trending_up_rounded,
  'cashback' => Icons.redeem_rounded,
  'other_income' => Icons.south_west_rounded,
  'transfer' => Icons.swap_horiz_rounded,
  _ => Icons.more_horiz_rounded,
};
