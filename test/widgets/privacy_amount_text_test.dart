import 'package:akarsaku/shared/providers/privacy_mode_provider.dart';
import 'package:akarsaku/shared/widgets/privacy_amount_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  testWidgets('menampilkan nominal & wajib tabularFigures', (tester) async {
    await pumpWidgetWithTheme(tester, const PrivacyAmountText(125000));
    expect(find.text('Rp 125.000'), findsOneWidget);
    final text = tester.widget<Text>(find.text('Rp 125.000'));
    expect(
      text.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(text.style!.letterSpacing, lessThan(0));
  });

  testWidgets('privacy mode menyamarkan secara instan tanpa ubah layout', (
    tester,
  ) async {
    final c = await pumpWidgetWithTheme(
      tester,
      const SizedBox(width: 200, child: PrivacyAmountText(125000, fit: true)),
    );
    final before = tester.getSize(find.byType(PrivacyAmountText));
    c.read(privacyModeProvider.notifier).set(true);
    await tester.pump();
    expect(find.text('Rp ••••••'), findsOneWidget);
    expect(find.text('Rp 125.000'), findsNothing);
    expect(tester.getSize(find.byType(PrivacyAmountText)), before);
  });

  testWidgets('nominal miliaran muat di 360px tanpa overflow', (tester) async {
    await pumpWidgetWithTheme(
      tester,
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          width: double.infinity,
          child: PrivacyAmountText(
            9999999999,
            fit: true,
            style: TextStyle(fontSize: 48, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Rp 9.999.999.999'), findsOneWidget);
    expect(
      tester.getSize(find.byType(PrivacyAmountText)).width,
      lessThanOrEqualTo(328),
    );
  });

  test('render()', () {
    expect(PrivacyAmountText.render(-5000, privacy: false), '-Rp 5.000');
    expect(PrivacyAmountText.render(5000, privacy: true), 'Rp ••••••');
    expect(
      PrivacyAmountText.render(1200000, privacy: false, compact: true),
      'Rp 1,2 jt',
    );
  });
}
