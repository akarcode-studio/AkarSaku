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
}
