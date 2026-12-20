import 'package:flutter/foundation.dart';

enum GoalInstrument {
  rdpu('rdpu', 'RDPU'),
  obligasiSbn('obligasi_sbn', 'Obligasi SBN'),
  deposito('deposito', 'Deposito'),
  emas('emas', 'Emas');

  const GoalInstrument(this.wire, this.label);
  final String wire;
  final String label;

  static GoalInstrument fromWire(String v) => values.firstWhere(
    (i) => i.wire == v,
    orElse: () => GoalInstrument.rdpu,
  );
}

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
    this.instrument,
  });

  final String id;
  final String title;
  final int targetAmount;
  final int currentAmount;
  final int monthlyContribution;
  final int? payYourselfFirstPct;
  final bool isEmergencyFund;
  final GoalInstrument? instrument;

  Goal copyWith({
    String? title,
    int? targetAmount,
    int? currentAmount,
    int? monthlyContribution,
    int? payYourselfFirstPct,
    bool? isEmergencyFund,
    GoalInstrument? instrument,
  }) => Goal(
    id: id,
    title: title ?? this.title,
    targetAmount: targetAmount ?? this.targetAmount,
    currentAmount: currentAmount ?? this.currentAmount,
    monthlyContribution: monthlyContribution ?? this.monthlyContribution,
    payYourselfFirstPct: payYourselfFirstPct ?? this.payYourselfFirstPct,
    isEmergencyFund: isEmergencyFund ?? this.isEmergencyFund,
    instrument: instrument ?? this.instrument,
  );

  Map<String, Object?> toMap() => {
    'title': title,
    'targetAmount': targetAmount,
    'currentAmount': currentAmount,
    'monthlyContribution': monthlyContribution,
    'payYourselfFirstPct': payYourselfFirstPct,
    'isEmergencyFund': isEmergencyFund,
    if (instrument != null) 'instrument': instrument!.wire,
  };

  factory Goal.fromMap(String id, Map<String, Object?> m) => Goal(
    id: id,
    title: m['title'] as String,
    targetAmount: m['targetAmount'] as int,
    currentAmount: (m['currentAmount'] as int?) ?? 0,
    monthlyContribution: (m['monthlyContribution'] as int?) ?? 0,
    payYourselfFirstPct: m['payYourselfFirstPct'] as int?,
    isEmergencyFund: (m['isEmergencyFund'] as bool?) ?? false,
    instrument: m['instrument'] == null
        ? null
        : GoalInstrument.fromWire(m['instrument'] as String),
  );
}
