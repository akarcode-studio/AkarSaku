import 'package:flutter/foundation.dart';

enum CommitmentType {
  bill('bill', 'Tagihan'),
  installment('installment', 'Cicilan'),
  paylater('paylater', 'Paylater'),
  subscription('subscription', 'Langganan');

  const CommitmentType(this.wire, this.label);
  final String wire;
  final String label;
  static CommitmentType fromWire(String v) =>
      values.firstWhere((t) => t.wire == v, orElse: () => CommitmentType.bill);
}

enum Frequency {
  daily('daily'),
  weekly('weekly'),
  monthly('monthly'),
  yearly('yearly'),
  once('once');

  const Frequency(this.wire);
  final String wire;
  static Frequency fromWire(String v) =>
      values.firstWhere((t) => t.wire == v, orElse: () => Frequency.monthly);
}

@immutable
class Commitment {
  const Commitment({
    required this.id,
    required this.title,
    required this.type,
    required this.amount,
    required this.frequency,
    required this.nextDueDate,
    this.remainingTenor,
    this.isPaidThisCycle = false,
  });

  final String id;
  final String title;
  final CommitmentType type;
  final int amount;
  final Frequency frequency;
  final DateTime nextDueDate;
  final int? remainingTenor;
  final bool isPaidThisCycle;

  /// Semua tanggal jatuh tempo (yang belum dibayar) dari [from] s/d [until]
  /// (eksklusif).
  Iterable<DateTime> occurrencesBetween(DateTime from, DateTime until) sync* {
    var d = nextDueDate;
    var paidSkip = isPaidThisCycle;
    var left = remainingTenor;
    var guard = 0;
    while (d.isBefore(until) && guard++ < 1000) {
      if (left != null && left <= 0) return;
      if (!d.isBefore(from) && !paidSkip) yield d;
      paidSkip = false;
      if (left != null) left--;
      final next = _advance(d);
      if (next == null) return;
      d = next;
    }
  }

  DateTime? _advance(DateTime d) => switch (frequency) {
    Frequency.daily => DateTime(d.year, d.month, d.day + 1),
    Frequency.weekly => DateTime(d.year, d.month, d.day + 7),
    Frequency.monthly => DateTime(d.year, d.month + 1, d.day),
    Frequency.yearly => DateTime(d.year + 1, d.month, d.day),
    Frequency.once => null,
  };

  /// Total kewajiban yang jatuh tempo dalam rentang [from, until).
  int totalDueBetween(DateTime from, DateTime until) =>
      occurrencesBetween(from, until).length * amount;

  Commitment copyWith({
    String? title,
    CommitmentType? type,
    int? amount,
    Frequency? frequency,
    DateTime? nextDueDate,
    bool? isPaidThisCycle,
    int? remainingTenor,
  }) => Commitment(
    id: id,
    title: title ?? this.title,
    type: type ?? this.type,
    amount: amount ?? this.amount,
    frequency: frequency ?? this.frequency,
    nextDueDate: nextDueDate ?? this.nextDueDate,
    remainingTenor: remainingTenor ?? this.remainingTenor,
    isPaidThisCycle: isPaidThisCycle ?? this.isPaidThisCycle,
  );

  Map<String, Object?> toMap() => {
    'title': title,
    'type': type.wire,
    'amount': amount,
    'frequency': frequency.wire,
    'nextDueDate': nextDueDate,
    'remainingTenor': remainingTenor,
    'isPaidThisCycle': isPaidThisCycle,
  };

  factory Commitment.fromMap(String id, Map<String, Object?> m) => Commitment(
    id: id,
    title: m['title'] as String,
    type: CommitmentType.fromWire(m['type'] as String),
    amount: m['amount'] as int,
    frequency: Frequency.fromWire(m['frequency'] as String),
    nextDueDate: m['nextDueDate'] as DateTime,
    remainingTenor: m['remainingTenor'] as int?,
    isPaidThisCycle: (m['isPaidThisCycle'] as bool?) ?? false,
  );
}
