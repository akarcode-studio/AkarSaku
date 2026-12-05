import 'package:flutter/foundation.dart';

/// Kelompok rasio 50/30/20 untuk analitik.
enum SpendingGroup { needs, wants, savings, income, transfer }

@immutable
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.icon,
    this.group = SpendingGroup.needs,
  });

  final String id;
  final String name;

  /// Kode ikon Material (codePoint) agar bisa disimpan di Firestore.
  final int icon;
  final SpendingGroup group;
}
