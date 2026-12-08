import 'package:flutter/foundation.dart';

enum BudgetPeriod { weekly, monthly, yearly }

@immutable
class Budget {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.limitAmount,
    this.period = BudgetPeriod.monthly,
    this.alert80Sent = false,
    this.alert100Sent = false,
  });

  final String id;
  final String categoryId;
  final int limitAmount;
  final BudgetPeriod period;
  final bool alert80Sent;
  final bool alert100Sent;

  Budget copyWith({
    int? limitAmount,
    BudgetPeriod? period,
    bool? alert80Sent,
    bool? alert100Sent,
  }) => Budget(
    id: id,
    categoryId: categoryId,
    limitAmount: limitAmount ?? this.limitAmount,
    period: period ?? this.period,
    alert80Sent: alert80Sent ?? this.alert80Sent,
    alert100Sent: alert100Sent ?? this.alert100Sent,
  );

  Map<String, Object?> toMap() => {
    'categoryId': categoryId,
    'limitAmount': limitAmount,
    'period': period.name,
    'alert80Sent': alert80Sent,
    'alert100Sent': alert100Sent,
  };

  factory Budget.fromMap(String id, Map<String, Object?> m) => Budget(
    id: id,
    categoryId: m['categoryId'] as String,
    limitAmount: m['limitAmount'] as int,
    period: BudgetPeriod.values.firstWhere(
      (p) => p.name == m['period'],
      orElse: () => BudgetPeriod.monthly,
    ),
    alert80Sent: (m['alert80Sent'] as bool?) ?? false,
    alert100Sent: (m['alert100Sent'] as bool?) ?? false,
  );
}
