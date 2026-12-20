import 'package:flutter/foundation.dart';

/// Jenis penghasilan → faktor cadangan Jatah Harian (SPEC.md §1.1).
enum IncomeType {
  fixed('fixed', 'Tetap', 0.10),
  mixed('mixed', 'Campuran', 0.15),
  irregular('irregular', 'Tidak Tentu', 0.20);

  const IncomeType(this.wire, this.label, this.reserveFactor);
  final String wire;
  final String label;

  /// Faktor cadangan r.
  final double reserveFactor;

  /// r dalam basis point (untuk aritmetika int).
  int get reserveBps => (reserveFactor * 10000).round();

  static IncomeType fromWire(String v) =>
      values.firstWhere((t) => t.wire == v, orElse: () => IncomeType.fixed);
}

@immutable
class UserProfile {
  const UserProfile({
    required this.displayName,
    this.incomeType = IncomeType.fixed,
    this.paydayDate = 25,
    this.displayCurrency = 'IDR',
    this.dailyReminderEnabled = false,
  });

  final String displayName;
  final IncomeType incomeType;

  /// Tanggal gajian (1–31).
  final int paydayDate;
  final String displayCurrency;
  final bool dailyReminderEnabled;

  UserProfile copyWith({
    IncomeType? incomeType,
    int? paydayDate,
    String? displayName,
    String? displayCurrency,
    bool? dailyReminderEnabled,
  }) => UserProfile(
    displayName: displayName ?? this.displayName,
    incomeType: incomeType ?? this.incomeType,
    paydayDate: paydayDate ?? this.paydayDate,
    displayCurrency: displayCurrency ?? this.displayCurrency,
    dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
  );

  Map<String, Object?> toMap() => {
    'displayName': displayName,
    'incomeType': incomeType.wire,
    'paydayDate': paydayDate,
    'displayCurrency': displayCurrency,
    'dailyReminderEnabled': dailyReminderEnabled,
  };

  factory UserProfile.fromMap(Map<String, Object?> m) => UserProfile(
    displayName: (m['displayName'] as String?) ?? 'Kamu',
    incomeType: IncomeType.fromWire((m['incomeType'] as String?) ?? 'fixed'),
    paydayDate: (m['paydayDate'] as int?) ?? 25,
    displayCurrency: (m['displayCurrency'] as String?) ?? 'IDR',
    dailyReminderEnabled: (m['dailyReminderEnabled'] as bool?) ?? false,
  );
}
