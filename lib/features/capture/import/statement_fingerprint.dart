import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'statement_models.dart';

/// Catatan e-statement yang sudah pernah diimpor (Layer 1 Anti-Duplikat).
@immutable
class ImportedStatementRecord {
  const ImportedStatementRecord({
    required this.fingerprint,
    required this.bankLabel,
    required this.periodLabel,
    required this.importedAt,
  });

  final String fingerprint;
  final String bankLabel;
  final String periodLabel;
  final DateTime importedAt;

  Map<String, Object?> toJson() => {
    'fingerprint': fingerprint,
    'bankLabel': bankLabel,
    'periodLabel': periodLabel,
    'importedAt': importedAt.toIso8601String(),
  };

  factory ImportedStatementRecord.fromJson(Map<String, dynamic> m) =>
      ImportedStatementRecord(
        fingerprint: m['fingerprint'] as String,
        bankLabel: m['bankLabel'] as String,
        periodLabel: m['periodLabel'] as String,
        importedAt: DateTime.parse(m['importedAt'] as String),
      );
}

/// Fingerprint deterministik satu dokumen e-statement untuk mencegah
/// impor ganda dokumen yang sama persis.
abstract final class StatementFingerprint {
  static const _prefKey = 'imported_statements_registry_v1';

  /// Sinyal perubahan lokal agar `appDataSyncProvider` segera mendorong ke Firestore.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static String compute(ParsedStatement s) {
    final start = s.periodStart == null
        ? (s.rows.isEmpty ? '' : _ymd(s.rows.first.date))
        : _ymd(s.periodStart!);
    final end = s.periodEnd == null
        ? (s.rows.isEmpty ? '' : _ymd(s.rows.last.date))
        : _ymd(s.periodEnd!);
    final firstDesc = s.rows.isEmpty ? '' : s.rows.first.description.trim();
    final lastDesc = s.rows.isEmpty ? '' : s.rows.last.description.trim();
    return [
      s.bank.name,
      s.accountNumberMasked ?? '',
      start,
      end,
      '${s.openingBalanceCents}',
      '${s.closingBalanceCents}',
      '${s.rows.length}',
      firstDesc,
      lastDesc,
    ].join('|');
  }

  static String periodLabelOf(ParsedStatement s) {
    final start = s.periodStart ?? (s.rows.isEmpty ? null : s.rows.first.date);
    final end = s.periodEnd ?? (s.rows.isEmpty ? null : s.rows.last.date);
    if (start == null || end == null) return s.bank.label;
    return '${_ymd(start)} s/d ${_ymd(end)}';
  }

  static ImportedStatementRecord? findExisting(
    SharedPreferences prefs,
    ParsedStatement statement,
  ) {
    final fp = compute(statement);
    for (final r in _loadAll(prefs)) {
      if (r.fingerprint == fp) return r;
    }
    return null;
  }

  static Future<void> recordImported({
    required SharedPreferences prefs,
    required ParsedStatement statement,
    required DateTime now,
  }) async {
    final fp = compute(statement);
    final existing = _loadAll(prefs)..removeWhere((r) => r.fingerprint == fp);
    existing.add(
      ImportedStatementRecord(
        fingerprint: fp,
        bankLabel: statement.bank.label,
        periodLabel: periodLabelOf(statement),
        importedAt: now,
      ),
    );
    await prefs.setString(
      _prefKey,
      jsonEncode([for (final r in existing) r.toJson()]),
    );
    revision.value++;
  }

  /// Bersihkan seluruh riwayat fingerprint e-statement (saat reset data dari 0).
  static Future<void> clearAll(SharedPreferences prefs) async {
    await prefs.remove(_prefKey);
    revision.value++;
  }

  /// Ekspor JSON saat ini untuk sinkronisasi Firestore.
  static String exportJson(SharedPreferences prefs) =>
      prefs.getString(_prefKey) ?? '[]';

  /// Terapkan snapshot fingerprint dari Firestore.
  static Future<void> applyRemote(SharedPreferences prefs, String raw) async {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      await prefs.setString(_prefKey, raw);
    } on Object {
      // Abaikan payload rusak.
    }
  }

  static List<ImportedStatementRecord> _loadAll(SharedPreferences prefs) {
    final raw = prefs.getString(_prefKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return [
        for (final item in list)
          ImportedStatementRecord.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
      ];
    } catch (_) {
      return [];
    }
  }

  static String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
