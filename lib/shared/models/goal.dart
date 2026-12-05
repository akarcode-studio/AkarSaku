import 'package:flutter/foundation.dart';

@immutable
class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
    required this.monthlyContribution,
    this.payYourselfFirstPct,
    this.isEmergencyFund = false,
  });

  final String id;
  final String title;
  final int targetAmount;
  final int currentAmount;
  final int monthlyContribution;
  final int? payYourselfFirstPct;
  final bool isEmergencyFund;

  Map<String, Object?> toMap() => {
    'title': title,
    'targetAmount': targetAmount,
    'currentAmount': currentAmount,
    'monthlyContribution': monthlyContribution,
    'payYourselfFirstPct': payYourselfFirstPct,
    'isEmergencyFund': isEmergencyFund,
  };

  factory Goal.fromMap(String id, Map<String, Object?> m) => Goal(
    id: id,
    title: m['title'] as String,
    targetAmount: m['targetAmount'] as int,
    currentAmount: (m['currentAmount'] as int?) ?? 0,
    monthlyContribution: (m['monthlyContribution'] as int?) ?? 0,
    payYourselfFirstPct: m['payYourselfFirstPct'] as int?,
    isEmergencyFund: (m['isEmergencyFund'] as bool?) ?? false,
  );
}
