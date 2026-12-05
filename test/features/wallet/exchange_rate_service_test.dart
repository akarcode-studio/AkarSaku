import 'package:akarsaku/features/wallet/domain/exchange_rate_service.dart';
import 'package:akarsaku/shared/providers/finance_providers.dart';
import 'package:akarsaku/shared/providers/preferences_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('FrankfurterClient.parseResponse mengonversi base IDR ke IDR per unit bulat', () {
    const json =
        '{"base":"IDR","date":"2026-12-06","rates":{"USD":0.0000625,"SGD":0.0000833333}}';
    final parsed = FrankfurterClient.parseResponse(json);
    expect(parsed['USD'], 16000);
    expect(parsed['SGD'], 12000);
  });

  test(
    'ExchangeRateNotifier memakai cache 24 jam dan refresh saat kedaluwarsa',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var now = DateTime(2026, 12, 6, 9, 0);
      var fetchCount = 0;

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => now),
          fxRateFetcherProvider.overrideWithValue(() async {
            fetchCount++;
            return {'USD': 16100, 'SGD': 12050};
          }),
        ],
      );
      addTearDown(container.dispose);

      // Pertama kali belum ada cache → fetch.
      await container.read(exchangeRateProvider.notifier).refreshIfNeeded();
      expect(fetchCount, 1);
      expect(container.read(exchangeRateProvider).rateToIdr('USD'), 16100);
      expect(
        container.read(exchangeRateProvider).convertToIdr(100, 'USD'),
        1610000,
      );

      // 12 jam kemudian masih dalam cache 24 jam → tidak fetch.
      now = now.add(const Duration(hours: 12));
      await container.read(exchangeRateProvider.notifier).refreshIfNeeded();
      expect(fetchCount, 1);

      // 25 jam kemudian cache kedaluwarsa → fetch lagi.
      now = now.add(const Duration(hours: 13));
      await container.read(exchangeRateProvider.notifier).refreshIfNeeded();
      expect(fetchCount, 2);
    },
  );

  test('Kurs manual memprioritaskan kurs otomatis dan bisa direset', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        fxRateFetcherProvider.overrideWithValue(() async => {'USD': 16000}),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(exchangeRateProvider.notifier);
    await notifier.refreshIfNeeded(force: true);
    expect(container.read(exchangeRateProvider).rateToIdr('USD'), 16000);
    expect(container.read(exchangeRateProvider).isManual('USD'), isFalse);

    await notifier.setManualRate('USD', 16500);
    expect(container.read(exchangeRateProvider).rateToIdr('USD'), 16500);
    expect(container.read(exchangeRateProvider).isManual('USD'), isTrue);
    expect(container.read(exchangeRateProvider).hasManualOverrides, isTrue);

    await notifier.clearManualRate('USD');
    expect(container.read(exchangeRateProvider).rateToIdr('USD'), 16000);
    expect(container.read(exchangeRateProvider).isManual('USD'), isFalse);
  });
}
