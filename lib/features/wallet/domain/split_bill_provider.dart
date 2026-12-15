import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/transaction.dart';
import '../../../shared/providers/finance_providers.dart';
import '../../../shared/providers/preferences_provider.dart';

@immutable
class SplitParticipant {
  const SplitParticipant({
    required this.name,
    required this.amount,
    this.isPaid = false,
  });

  final String name;
  final int amount;
  final bool isPaid;

  SplitParticipant copyWith({bool? isPaid}) => SplitParticipant(
    name: name,
    amount: amount,
    isPaid: isPaid ?? this.isPaid,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'amount': amount,
    'isPaid': isPaid,
  };

  factory SplitParticipant.fromJson(Map<String, dynamic> m) => SplitParticipant(
    name: m['name'] as String,
    amount: (m['amount'] as num).round(),
    isPaid: (m['isPaid'] as bool?) ?? false,
  );
}

@immutable
class SplitBillRecord {
  const SplitBillRecord({
    required this.id,
    required this.title,
    required this.totalAmount,
    required this.myShare,
    required this.accountId,
    required this.createdAt,
    required this.participants,
  });

  final String id;
  final String title;
  final int totalAmount;
  final int myShare;
  final String accountId;
  final DateTime createdAt;
  final List<SplitParticipant> participants;

  int get unpaidReceivable =>
      participants.where((p) => !p.isPaid).fold<int>(0, (s, p) => s + p.amount);

  bool get isAllSettled => participants.every((p) => p.isPaid);

  /// Bagi rata [totalAmount] untuk [totalPeople] (termasuk saya + daftar [friendNames]).
  /// Sisa pembagian bulat ditanggung `myShare` sehingga jumlah tetap presisi 100%.
  factory SplitBillRecord.equalSplit({
    required String id,
    required String title,
    required int totalAmount,
    required String accountId,
    required DateTime createdAt,
    required List<String> friendNames,
  }) {
    final totalPeople = friendNames.length + 1;
    final perPerson = totalAmount ~/ totalPeople;
    final friendsTotal = perPerson * friendNames.length;
    final myShare = totalAmount - friendsTotal;
    return SplitBillRecord(
      id: id,
      title: title,
      totalAmount: totalAmount,
      myShare: myShare,
      accountId: accountId,
      createdAt: createdAt,
      participants: [
        for (final name in friendNames)
          SplitParticipant(name: name, amount: perPerson),
      ],
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'totalAmount': totalAmount,
    'myShare': myShare,
    'accountId': accountId,
    'createdAt': createdAt.toIso8601String(),
    'participants': [for (final p in participants) p.toJson()],
  };

  factory SplitBillRecord.fromJson(Map<String, dynamic> m) => SplitBillRecord(
    id: m['id'] as String,
    title: m['title'] as String,
    totalAmount: (m['totalAmount'] as num).round(),
    myShare: (m['myShare'] as num).round(),
    accountId: m['accountId'] as String,
    createdAt: DateTime.parse(m['createdAt'] as String),
    participants: [
      for (final item in (m['participants'] as List?) ?? const [])
        SplitParticipant.fromJson(Map<String, dynamic>.from(item as Map)),
    ],
  );
}

const _kSplitBillsKey = 'akarsaku_split_bills_v1';

final splitBillProvider =
    NotifierProvider<SplitBillNotifier, List<SplitBillRecord>>(
      SplitBillNotifier.new,
    );

class SplitBillNotifier extends Notifier<List<SplitBillRecord>> {
  @override
  List<SplitBillRecord> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_kSplitBillsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return [
        for (final item in list)
          SplitBillRecord.fromJson(Map<String, dynamic>.from(item as Map)),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _save(List<SplitBillRecord> next) async {
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(
          _kSplitBillsKey,
          jsonEncode([for (final b in next) b.toJson()]),
        );
  }

  /// Buat tagihan patungan baru (opsional langsung catat pengeluaran talangan penuh).
  Future<void> createEqualSplit({
    required String title,
    required int totalAmount,
    required String accountId,
    required List<String> friendNames,
    bool recordFullExpenseNow = true,
  }) async {
    if (totalAmount <= 0 || friendNames.isEmpty) return;
    final now = ref.read(clockProvider)();
    final fin = ref.read(financeProvider.notifier);
    final bill = SplitBillRecord.equalSplit(
      id: 'sb-${now.microsecondsSinceEpoch}',
      title: title.trim(),
      totalAmount: totalAmount,
      accountId: accountId,
      createdAt: now,
      friendNames: friendNames,
    );
    if (recordFullExpenseNow) {
      await fin.addTransaction(
        TransactionRecord(
          id: fin.newId(),
          accountId: accountId,
          type: TxType.expense,
          amount: totalAmount,
          categoryId: 'food',
          title: 'Patungan: ${bill.title}',
          date: now,
        ),
      );
    }
    await _save([bill, ...state]);
  }

  /// Tandai teman sudah bayar → otomatis catat pemasukan penggantian ke rekening.
  Future<void> markParticipantPaid({
    required String billId,
    required int participantIndex,
  }) async {
    final idx = state.indexWhere((b) => b.id == billId);
    if (idx < 0) return;
    final bill = state[idx];
    if (participantIndex < 0 || participantIndex >= bill.participants.length) {
      return;
    }
    final p = bill.participants[participantIndex];
    if (p.isPaid) return;

    final fin = ref.read(financeProvider.notifier);
    await fin.addTransaction(
      TransactionRecord(
        id: fin.newId(),
        accountId: bill.accountId,
        type: TxType.income,
        amount: p.amount,
        categoryId: 'cashback',
        title: 'Bayar Patungan ${bill.title} (${p.name})',
        date: ref.read(clockProvider)(),
      ),
    );

    final updatedParticipants = [
      for (var i = 0; i < bill.participants.length; i++)
        i == participantIndex
            ? bill.participants[i].copyWith(isPaid: true)
            : bill.participants[i],
    ];
    final updatedBill = SplitBillRecord(
      id: bill.id,
      title: bill.title,
      totalAmount: bill.totalAmount,
      myShare: bill.myShare,
      accountId: bill.accountId,
      createdAt: bill.createdAt,
      participants: updatedParticipants,
    );
    await _save([
      for (var i = 0; i < state.length; i++) i == idx ? updatedBill : state[i],
    ]);
  }

  Future<void> deleteBill(String billId) => _save([
    for (final b in state)
      if (b.id != billId) b,
  ]);

  Future<void> clearAll() async {
    state = const [];
    await ref.read(sharedPreferencesProvider).remove(_kSplitBillsKey);
  }

  /// Ekspor JSON untuk sinkronisasi ke Firestore `users/{uid}/app_data/split_bills`.
  String get json => jsonEncode([for (final b in state) b.toJson()]);

  /// Terapkan snapshot dari Firestore; JSON rusak diabaikan.
  Future<void> applyRemote(String raw) async {
    try {
      final list = jsonDecode(raw) as List;
      final next = [
        for (final item in list)
          SplitBillRecord.fromJson(Map<String, dynamic>.from(item as Map)),
      ];
      await _save(next);
    } on Object {
      // Abaikan payload rusak.
    }
  }
}
