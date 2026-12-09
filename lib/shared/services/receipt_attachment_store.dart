import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/preferences_provider.dart';

const _kReceiptsKey = 'transaction_receipt_paths_v1';

/// Penyimpanan lokal path foto struk per transaksi (`txId` → `filePath`)
/// + ekstraksi cepat angka nominal dari nama file/teks struk.
final receiptAttachmentProvider =
    NotifierProvider<ReceiptAttachmentNotifier, Map<String, String>>(
      ReceiptAttachmentNotifier.new,
    );

class ReceiptAttachmentNotifier extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(_kReceiptsKey);
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return {
          for (final e in decoded.entries) e.key.toString(): e.value.toString(),
        };
      }
    } catch (_) {}
    return const {};
  }

  Future<void> attach(String txId, String filePath) async {
    final next = {...state, txId: filePath};
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_kReceiptsKey, jsonEncode(next));
  }

  Future<void> remove(String txId) async {
    if (!state.containsKey(txId)) return;
    final next = {...state}..remove(txId);
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_kReceiptsKey, jsonEncode(next));
  }

  /// Ekstrak kandidat nominal uang dari teks / nama file struk
  /// (mis. `struk_kopi_45000.jpg` atau `TOTAL Rp 125.500` → `125500`).
  static int? extractAmountHint(String text) {
    final rpMatch = RegExp(
      r'(?:rp|total|idr)\s*[:.]?\s*([\d.,]{4,15})',
      caseSensitive: false,
    ).firstMatch(text);
    if (rpMatch != null) {
      final digits = rpMatch.group(1)!.replaceAll(RegExp(r'\D'), '');
      final val = int.tryParse(digits);
      if (val != null && val >= 500 && val <= 9999999999) return val;
    }
    return null;
  }
}
