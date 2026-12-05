import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/providers/finance_providers.dart';
import '../../../shared/providers/preferences_provider.dart';

/// Fungsi pengambil kurs dari Frankfurter API (bisa di-override di test).
/// Mengembalikan peta `{ 'USD': 16200, 'SGD': 12000, ... }` dalam satuan
/// Rupiah bulat (`int`) per 1 unit mata uang asing.
typedef FxRateFetcher = Future<Map<String, int>> Function();

/// State kurs mata uang asing terhadap IDR.
@immutable
class ExchangeRateState {
  const ExchangeRateState({
    required this.autoRatesToIdr,
    this.manualRatesToIdr = const {},
    this.lastUpdatedAt,
    this.isRefreshing = false,
    this.errorMessage,
  });

  /// Kurs otomatis (Frankfurter / fallback), satuan: IDR per 1 unit asing.
  final Map<String, int> autoRatesToIdr;

  /// Kurs manual override dari user, satuan: IDR per 1 unit asing.
  final Map<String, int> manualRatesToIdr;

  /// Waktu terakhir kurs otomatis berhasil disegarkan.
  final DateTime? lastUpdatedAt;

  final bool isRefreshing;
  final String? errorMessage;

  /// Mata uang yang didukung secara default di UI kurs.
  static const supportedCurrencies = [
    'USD',
    'SGD',
    'EUR',
    'GBP',
    'AUD',
    'MYR',
    'JPY',
  ];

  /// Fallback konservatif bila offline & belum pernah cache.
  static const fallbackRatesToIdr = <String, int>{
    'USD': 16200,
    'SGD': 12100,
    'EUR': 17500,
    'GBP': 20500,
    'AUD': 10600,
    'MYR': 3650,
    'JPY': 108,
  };

  /// Apakah ada minimal satu kurs manual yang aktif.
  bool get hasManualOverrides => manualRatesToIdr.isNotEmpty;

  /// Kurs efektif (IDR per 1 unit mata uang). Manual memprioritaskan otomatis.
  int rateToIdr(String currency) {
    final code = currency.toUpperCase();
    if (code == 'IDR') return 1;
    return manualRatesToIdr[code] ??
        autoRatesToIdr[code] ??
        fallbackRatesToIdr[code] ??
        1;
  }

  /// Apakah mata uang tertentu sedang memakai kurs manual.
  bool isManual(String currency) =>
      manualRatesToIdr.containsKey(currency.toUpperCase());

  /// Konversi nominal [amount] dalam [currency] ke IDR (integer murni).
  int convertToIdr(int amount, String currency) {
    if (currency.toUpperCase() == 'IDR') return amount;
    return amount * rateToIdr(currency);
  }

  /// Apakah cache sudah kedaluwarsa (> 24 jam).
  bool isCacheExpired(DateTime now) {
    final updated = lastUpdatedAt;
    if (updated == null) return true;
    return now.difference(updated) >= const Duration(hours: 24);
  }

  ExchangeRateState copyWith({
    Map<String, int>? autoRatesToIdr,
    Map<String, int>? manualRatesToIdr,
    DateTime? lastUpdatedAt,
    bool? isRefreshing,
    String? errorMessage,
    bool clearError = false,
  }) => ExchangeRateState(
    autoRatesToIdr: autoRatesToIdr ?? this.autoRatesToIdr,
    manualRatesToIdr: manualRatesToIdr ?? this.manualRatesToIdr,
    lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
  );
}

/// Layanan pengambil kurs dari Frankfurter API (cache lokal 24 jam).
abstract final class FrankfurterClient {
  static final _uri = Uri.parse(
    'https://api.frankfurter.dev/v1/latest?base=IDR&symbols=${ExchangeRateState.supportedCurrencies.join(',')}',
  );

  /// Parse respons JSON Frankfurter (`{"base":"IDR","rates":{"USD":0.0000617,...}}`)
  /// menjadi IDR bulat per 1 unit mata uang asing.
  static Map<String, int> parseResponse(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format respons kurs tidak valid.');
    }
    final rates = decoded['rates'];
    if (rates is! Map<String, dynamic>) {
      throw const FormatException('Field rates tidak ditemukan.');
    }
    final result = <String, int>{};
    for (final entry in rates.entries) {
      final v = (entry.value as num?)?.toDouble();
      if (v != null && v > 0) {
        result[entry.key.toUpperCase()] = (1.0 / v).round();
      }
    }
    return result;
  }

  /// Ambil kurs terbaru dari Frankfurter API via `HttpClient` standar Dart.
  static Future<Map<String, int>> fetch() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(_uri);
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${res.statusCode}', uri: _uri);
      }
      final body = await res.transform(utf8.decoder).join();
      return parseResponse(body);
    } finally {
      client.close(force: true);
    }
  }
}

final fxRateFetcherProvider = Provider<FxRateFetcher>(
  (_) => FrankfurterClient.fetch,
);

final exchangeRateProvider =
    NotifierProvider<ExchangeRateNotifier, ExchangeRateState>(
      ExchangeRateNotifier.new,
    );

class ExchangeRateNotifier extends Notifier<ExchangeRateState> {
  @override
  ExchangeRateState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final cached = _readIntMap(prefs, PrefKeys.fxRatesCache);
    final manual = _readIntMap(prefs, PrefKeys.fxManualRates);
    final updatedMs = prefs.getInt(PrefKeys.fxRatesUpdatedAt);
    return ExchangeRateState(
      autoRatesToIdr: {...ExchangeRateState.fallbackRatesToIdr, ...cached},
      manualRatesToIdr: manual,
      lastUpdatedAt: updatedMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(updatedMs),
    );
  }

  /// Segarkan kurs dari Frankfurter API jika [force] atau cache > 24 jam.
  Future<void> refreshIfNeeded({bool force = false}) async {
    final now = ref.read(clockProvider)();
    if (!force && !state.isCacheExpired(now)) return;
    if (state.isRefreshing) return;

    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final fetched = await ref.read(fxRateFetcherProvider)();
      final merged = {...state.autoRatesToIdr, ...fetched};
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(PrefKeys.fxRatesCache, jsonEncode(merged));
      await prefs.setInt(PrefKeys.fxRatesUpdatedAt, now.millisecondsSinceEpoch);
      state = state.copyWith(
        autoRatesToIdr: merged,
        lastUpdatedAt: now,
        isRefreshing: false,
        clearError: true,
      );
    } catch (_) {
      state = state.copyWith(
        isRefreshing: false,
        errorMessage:
            'Gagal memperbarui kurs otomatis. Memakai kurs tersimpan.',
      );
    }
  }

  /// Tetapkan kurs manual untuk satu mata uang (IDR per 1 unit).
  Future<void> setManualRate(String currency, int idrPerUnit) async {
    if (idrPerUnit <= 0) return;
    final code = currency.toUpperCase();
    if (code == 'IDR') return;
    final updated = {...state.manualRatesToIdr, code: idrPerUnit};
    await ref
        .read(sharedPreferencesProvider)
        .setString(PrefKeys.fxManualRates, jsonEncode(updated));
    state = state.copyWith(manualRatesToIdr: updated, clearError: true);
  }

  /// Hapus kurs manual untuk satu mata uang (kembali ke kurs otomatis).
  Future<void> clearManualRate(String currency) async {
    final code = currency.toUpperCase();
    if (!state.manualRatesToIdr.containsKey(code)) return;
    final updated = {...state.manualRatesToIdr}..remove(code);
    await ref
        .read(sharedPreferencesProvider)
        .setString(PrefKeys.fxManualRates, jsonEncode(updated));
    state = state.copyWith(manualRatesToIdr: updated);
  }

  static Map<String, int> _readIntMap(SharedPreferences prefs, String key) {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      return {
        for (final e in decoded.entries)
          if (e.value is num)
            e.key.toString().toUpperCase(): (e.value as num).round(),
      };
    } catch (_) {
      return const {};
    }
  }
}
