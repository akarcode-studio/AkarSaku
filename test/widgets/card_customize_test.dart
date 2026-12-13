import 'package:akarsaku/features/wallet/widgets/card_customize_sheet.dart';
import 'package:akarsaku/shared/providers/finance_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  testWidgets('nomor kartu: spasi per 4 digit, tersimpan hanya 4 terakhir', (
    tester,
  ) async {
    final c = await pumpApp(tester);
    final account = c.read(financeProvider).sortedAccounts.first;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          home: Scaffold(body: CardCustomizeSheet(account: account)),
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Nomor Kartu'),
      '4413580900294764',
    );
    await tester.enterText(find.widgetWithText(TextField, 'Expiry'), '0731');
    await tester.pump();
    expect(find.text('4413 5809 0029 4764'), findsOneWidget);
    expect(find.text('07/31'), findsOneWidget);

    await tester.tap(find.text('Simpan Tampilan Kartu'));
    await tester.pumpAndSettle();
    final saved = c.read(financeProvider).accountById(account.id)!;
    expect(saved.maskedNumber, '•••• 4764');
    expect(saved.expiry, '07/31');
  });
}
