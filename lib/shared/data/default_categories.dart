import 'package:material_ui/material_ui.dart';

import '../models/category.dart';

final List<Category> defaultCategories = [
  Category(
    id: 'food',
    name: 'Makan',
    icon: Icons.restaurant_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'transport',
    name: 'Transport',
    icon: Icons.directions_car_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'shopping',
    name: 'Belanja',
    icon: Icons.shopping_bag_rounded.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'bills',
    name: 'Tagihan',
    icon: Icons.receipt_long_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
  Category(
    id: 'coffee',
    name: 'Kopi & Jajan',
    icon: Icons.local_cafe_rounded.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'subscription',
    name: 'Langganan',
    icon: Icons.subscriptions_rounded.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'entertainment',
    name: 'Hiburan',
    icon: Icons.movie_rounded.codePoint,
    group: SpendingGroup.wants,
  ),
  Category(
    id: 'health',
    name: 'Kesehatan',
    icon: Icons.favorite_rounded.codePoint,
    group: SpendingGroup.needs,
  ),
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
  Category(
    id: 'salary',
    name: 'Gaji',
    icon: Icons.payments_rounded.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'other_income',
    name: 'Pemasukan Lain',
    icon: Icons.south_west_rounded.codePoint,
    group: SpendingGroup.income,
  ),
  Category(
    id: 'transfer',
    name: 'Transfer Sendiri',
    icon: Icons.swap_horiz_rounded.codePoint,
    group: SpendingGroup.transfer,
  ),
];

Category categoryById(String id) => defaultCategories.firstWhere(
  (c) => c.id == id,
  orElse: () => defaultCategories.firstWhere((c) => c.id == 'other'),
);

/// Ikon konstan per kategori (hindari IconData dinamis → tree-shaking aman).
IconData categoryIcon(String id) => switch (id) {
  'food' => Icons.restaurant_rounded,
  'transport' => Icons.directions_car_rounded,
  'shopping' => Icons.shopping_bag_rounded,
  'bills' => Icons.receipt_long_rounded,
  'coffee' => Icons.local_cafe_rounded,
  'subscription' => Icons.subscriptions_rounded,
  'entertainment' => Icons.movie_rounded,
  'health' => Icons.favorite_rounded,
  'savings' => Icons.savings_rounded,
  'salary' => Icons.payments_rounded,
  'other_income' => Icons.south_west_rounded,
  'transfer' => Icons.swap_horiz_rounded,
  _ => Icons.more_horiz_rounded,
};
