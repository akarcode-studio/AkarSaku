import 'dart:convert';
import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../providers/auth_providers.dart';
import '../providers/preferences_provider.dart';

const _kReceiptsKey = 'transaction_receipt_paths_v1';
const _kMaxReceiptBytes = 5 * 1024 * 1024;

/// Path foto struk per transaksi (`txId` → `filePath`) di perangkat ini,
/// dicadangkan ke Firebase Storage (`users/{uid}/receipts/{txId}`) agar
/// terbuka di perangkat lain, + ekstraksi cepat angka nominal dari struk.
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

  final _missing = <String>{};

  Reference? _remote(String txId) {
    final uid = ref.read(currentUidProvider);
    if (!ref.read(firebaseEnabledProvider) || uid == null) return null;
    return FirebaseStorage.instance.ref('users/$uid/receipts/$txId');
  }

  Future<void> _persist(Map<String, String> next) async {
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_kReceiptsKey, jsonEncode(next));
  }

  Future<void> attach(String txId, String filePath) async {
    await _persist({...state, txId: filePath});
    _missing.remove(txId);
    final remote = _remote(txId);
    final file = File(filePath);
    if (remote == null ||
        !file.existsSync() ||
        file.lengthSync() >= _kMaxReceiptBytes) {
      return;
    }
    final type = filePath.toLowerCase().endsWith('.png')
        ? 'image/png'
        : 'image/jpeg';
    try {
      await remote.putFile(file, SettableMetadata(contentType: type));
    } on Object {
      // shortcut: gagal unggah tidak diulang otomatis, foto tetap ada lokal;
      // tambahkan antrean retry bila sering gagal.
    }
  }

  Future<void> remove(String txId) async {
    _remote(txId)?.delete().catchError((Object _) {});
    if (!state.containsKey(txId)) return;
    await _persist({...state}..remove(txId));
  }

  /// Hapus seluruh foto struk lokal & cloud milik user (saat reset data dari 0).
  Future<void> clearAll() async {
    for (final entry in state.entries) {
      _remote(entry.key)?.delete().catchError((Object _) {});
      final f = File(entry.value);
      if (f.existsSync()) {
        try {
          f.deleteSync();
        } on Object {
          // Abaikan bila file sudah tidak ada.
        }
      }
    }
    _missing.clear();
    state = const {};
    await ref.read(sharedPreferencesProvider).remove(_kReceiptsKey);
  }

  /// Path foto struk di perangkat ini; bila belum ada, coba unduh dari cloud.
  Future<String?> resolve(String txId) async {
    final local = state[txId];
    if (local != null && File(local).existsSync()) return local;
    final remote = _remote(txId);
    if (remote == null || _missing.contains(txId)) return null;
    File? file;
    try {
      final dir = await getApplicationDocumentsDirectory();
      file = File('${dir.path}/receipts/$txId')..createSync(recursive: true);
      await remote.writeToFile(file);
      await _persist({...state, txId: file.path});
      return file.path;
    } on Object catch (e) {
      if (e is FirebaseException && e.code == 'object-not-found') {
        _missing.add(txId);
      }
      if (file != null && file.existsSync()) file.deleteSync();
      return null;
    }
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
