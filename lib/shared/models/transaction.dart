import 'package:flutter/foundation.dart';

enum TxType {
  expense('expense', 'Keluar'),
  income('income', 'Masuk'),
  transfer('transfer', 'Transfer'),
  savingTransfer('saving_transfer', 'Sisihkan ke Goal');

  const TxType(this.wire, this.label);
  final String wire;
  final String label;

  static TxType fromWire(String v) =>
      values.firstWhere((t) => t.wire == v, orElse: () => TxType.expense);
}

@immutable
class TransactionRecord {
  const TransactionRecord({
    required this.id,
    required this.accountId,
    required this.type,
    required this.amount,
    this.currency = 'IDR',
    required this.categoryId,
    required this.title,
    this.note,
    required this.date,
    this.isVerifiedByPdf = false,
    this.pairedTransferId,
    this.mood,
    this.targetGoalId,
  }) : assert(amount > 0, 'amount wajib > 0 (nilai absolut)');

  final String id;
  final String accountId;
  final TxType type;

  /// Nilai absolut positif, satuan terkecil mata uang.
  final int amount;
  final String currency;
  final String categoryId;
  final String title;
  final String? note;
  final DateTime date;
  final bool isVerifiedByPdf;
  final String? pairedTransferId;
  final String? mood;

  /// Goal tujuan untuk tipe `savingTransfer`.
  final String? targetGoalId;

  /// Efek bertanda terhadap saldo akun: expense → -, income → +.
  /// Untuk transfer, tanda ditentukan oleh `transferOut`.
  int signedAmount({bool transferOut = true}) => switch (type) {
    TxType.expense => -amount,
    TxType.income => amount,
    TxType.transfer => transferOut ? -amount : amount,
    TxType.savingTransfer => -amount,
  };

  TransactionRecord copyWith({
    String? categoryId,
    bool? isVerifiedByPdf,
    String? pairedTransferId,
    TxType? type,
    String? note,
    String? targetGoalId,
  }) => TransactionRecord(
    id: id,
    accountId: accountId,
    type: type ?? this.type,
    amount: amount,
    currency: currency,
    categoryId: categoryId ?? this.categoryId,
    title: title,
    note: note ?? this.note,
    date: date,
    isVerifiedByPdf: isVerifiedByPdf ?? this.isVerifiedByPdf,
    pairedTransferId: pairedTransferId ?? this.pairedTransferId,
    mood: mood,
    targetGoalId: targetGoalId ?? this.targetGoalId,
  );

  Map<String, Object?> toMap() => {
    'accountId': accountId,
    'type': type.wire,
    'amount': amount,
    'currency': currency,
    'categoryId': categoryId,
    'title': title,
    'note': note,
    'date': date,
    'isVerifiedByPdf': isVerifiedByPdf,
    'pairedTransferId': pairedTransferId,
    'mood': mood,
    if (targetGoalId != null) 'targetGoalId': targetGoalId,
  };

  factory TransactionRecord.fromMap(String id, Map<String, Object?> m) =>
      TransactionRecord(
        id: id,
        accountId: m['accountId'] as String,
        type: TxType.fromWire(m['type'] as String),
        amount: m['amount'] as int,
        currency: (m['currency'] as String?) ?? 'IDR',
        categoryId: m['categoryId'] as String,
        title: m['title'] as String,
        note: m['note'] as String?,
        date: m['date'] as DateTime,
        isVerifiedByPdf: (m['isVerifiedByPdf'] as bool?) ?? false,
        pairedTransferId: m['pairedTransferId'] as String?,
        mood: m['mood'] as String?,
        targetGoalId: m['targetGoalId'] as String?,
      );
}
