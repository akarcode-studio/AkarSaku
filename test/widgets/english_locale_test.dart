import 'package:akarsaku/shared/providers/customization_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  testWidgets(
    'bahasa Inggris berlaku di semua tab, bukan hanya Customization',
    (tester) async {
      final c = await pumpApp(tester);
      await c.read(customizationProvider.notifier).setLocale(AppLocale.en);
      await tester.pumpAndSettle();

      expect(find.text('Daily Allowance'), findsOneWidget);
      expect(find.text('Jatah Harian'), findsNothing);
      expect(find.text('Kartu Terbaik'), findsNothing);

      final tabs = {
        'Wallet': ['Reconcile Balance', 'Cocokkan Saldo'],
        'Plan': ['Bills', 'Tagihan'],
        'Insights': ['Analytics', 'Analitik'],
      };
      for (final e in tabs.entries) {
        await tester.tap(find.text(e.key).last);
        await tester.pumpAndSettle();
        expect(find.text(e.value[0]), findsWidgets, reason: e.key);
        expect(find.text(e.value[1]), findsNothing, reason: e.key);
      }
    },
  );
}
