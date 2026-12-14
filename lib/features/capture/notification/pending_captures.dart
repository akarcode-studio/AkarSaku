import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/transaction.dart';
import '../../../shared/providers/finance_providers.dart';
import '../../../shared/providers/preferences_provider.dart';
import '../import/category_guesser.dart';
import 'bank_notification_parser.dart';

/// Jembatan ke `BankNotificationListener` (Android). No-op di platform lain.
abstract final class BankNotificationChannel {
  static const _c = MethodChannel('com.akarcode.akarsaku/bank_notif');

  static Future<List<Map<String, Object?>>> drain() async {
    if (!Platform.isAndroid) return const [];
    try {
      final raw = await _c.invokeMethod<String>('drain');
      return [
        for (final e in jsonDecode(raw ?? '[]') as List)
          (e as Map).cast<String, Object?>(),
      ];
    } on Object {
      return const [];
    }
  }

  static Future<void> openSettings() async {
    if (Platform.isAndroid) await _c.invokeMethod<void>('openSettings');
  }
}

/// Transaksi hasil baca notifikasi bank yang menunggu konfirmasi user.
final pendingCapturesProvider =
    NotifierProvider<PendingCaptures, List<ParsedBankNotification>>(
      PendingCaptures.new,
    );

class PendingCaptures extends Notifier<List<ParsedBankNotification>> {
  static const _key = 'pending_bank_captures_v1';

  @override
  List<ParsedBankNotification> build() {
    final listener = AppLifecycleListener(onResume: refresh);
    ref.onDispose(listener.dispose);
    Future.microtask(refresh);
    final raw = ref.read(sharedPreferencesProvider).getString(_key);
    if (raw == null) return const [];
    try {
      return [
        for (final e in jsonDecode(raw) as List)
          ParsedBankNotification.fromJson((e as Map).cast<String, Object?>()),
      ];
    } on Object {
      return const [];
    }
  }

  Future<void> refresh() async {
    final fresh = <ParsedBankNotification>[];
    try {
      for (final m in await BankNotificationChannel.drain()) {
        final p = BankNotificationParser.parse(
          package: m['package']! as String,
          text: m['text']! as String,
          at: DateTime.fromMillisecondsSinceEpoch(m['at']! as int),
        );
        if (p != null && !state.any((e) => e.id == p.id)) fresh.add(p);
      }
    } on Object {
      return;
    }
    if (fresh.isNotEmpty && ref.mounted) _set([...state, ...fresh]);
  }

  void _set(List<ParsedBankNotification> next) {
    state = next;
    final json = jsonEncode([for (final e in next) e.toJson()]);
    ref.read(sharedPreferencesProvider).setString(_key, json);
  }

  /// Tambah dari teks notifikasi yang ditempel user. False bila bukan transaksi.
  bool addFromText(String text) {
    final p = BankNotificationParser.parseText(
      bank: BankNotificationParser.detectBank(text),
      text: text,
      at: ref.read(clockProvider)(),
    );
    if (p == null) return false;
    if (!state.any((e) => e.id == p.id)) _set([...state, p]);
    return true;
  }

  void dismiss(String id) => _set([
    for (final e in state)
      if (e.id != id) e,
  ]);

  Future<void> clearAll() async {
    state = const [];
    await ref.read(sharedPreferencesProvider).remove(_key);
  }

  /// Catat ke rekening dengan `bankCode` yang sama (fallback: rekening pertama).
  /// Mengembalikan false bila belum ada rekening.
  Future<bool> confirm(String id) async {
    final p = state.where((e) => e.id == id).firstOrNull;
    final s = ref.read(financeProvider);
    final bank = p?.bankCode;
    final matched = s.accounts.where((a) => a.bankCode?.toUpperCase() == bank);
    final account = matched.firstOrNull ?? s.sortedAccounts.firstOrNull;
    if (p == null || account == null) return false;
    final notifier = ref.read(financeProvider.notifier);
    dismiss(id);
    await notifier.addTransaction(
      TransactionRecord(
        id: notifier.newId(),
        accountId: account.id,
        type: p.type,
        amount: p.amount,
        categoryId: CategoryGuesser.guess(
          p.text,
          isCredit: p.type == TxType.income,
        ),
        title: p.title,
        note: 'Auto-capture notifikasi bank',
        date: p.at,
      ),
    );
    return true;
  }
}
