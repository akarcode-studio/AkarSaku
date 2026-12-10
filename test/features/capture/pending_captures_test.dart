import 'dart:convert';

import 'package:akarsaku/features/capture/notification/bank_notification_parser.dart';
import 'package:akarsaku/features/capture/notification/pending_captures.dart';
import 'package:akarsaku/shared/models/transaction.dart';
import 'package:akarsaku/shared/providers/finance_providers.dart';
import 'package:akarsaku/shared/providers/preferences_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/demo_seed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('confirm mencatat transaksi ke rekening bank yang cocok', () async {
    final now = DateTime(2026, 12, 10, 9);
    final p = BankNotificationParser.parse(
      package: 'com.bca',
      text: 'Pembayaran Rp 25.000 di Warung Kopi',
      at: now,
    )!;
    SharedPreferences.setMockInitialValues({
      'pending_bank_captures_v1': jsonEncode([p.toJson()]),
    });
    final sp = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        clockProvider.overrideWithValue(() => now),
        localSeedProvider.overrideWithValue(demoSeed(now)),
      ],
    );
    addTearDown(c.dispose);

    expect(c.read(pendingCapturesProvider), hasLength(1));
    final before = c.read(financeProvider).transactions.length;
    final ok = await c.read(pendingCapturesProvider.notifier).confirm(p.id);
    expect(ok, isTrue);

    final s = c.read(financeProvider);
    expect(s.transactions, hasLength(before + 1));
    final tx = s.transactions.last;
    expect(tx.accountId, 'bca');
    expect(tx.amount, 25000);
    expect(tx.type, TxType.expense);
    expect(c.read(pendingCapturesProvider), isEmpty);
  });

  test('addFromText menambah item; teks non-transaksi ditolak', () async {
    final now = DateTime(2026, 12, 10, 9);
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sp),
        clockProvider.overrideWithValue(() => now),
        localSeedProvider.overrideWithValue(demoSeed(now)),
      ],
    );
    addTearDown(c.dispose);
    final n = c.read(pendingCapturesProvider.notifier);

    expect(n.addFromText('Halo apa kabar'), isFalse);
    expect(n.addFromText('BCA: Pembayaran Rp 12.000 di Warung'), isTrue);
    expect(n.addFromText('BCA: Pembayaran Rp 12.000 di Warung'), isTrue);
    expect(c.read(pendingCapturesProvider), hasLength(1));
  });
}
