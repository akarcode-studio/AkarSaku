import 'package:akarsaku/shared/widgets/app_splash_overlay.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'AppSplashOverlay dibungkus Material (bebas garis kuning) dan selesai mulus',
    (tester) async {
      AppSplashOverlay.enabled = true;
      addTearDown(() => AppSplashOverlay.enabled = false);

      await tester.pumpWidget(
        const MaterialApp(
          home: AppSplashOverlay(child: Scaffold(body: Text('Beranda'))),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Pastikan overlay berada dalam Material agar teks tidak bergaris bawah kuning.
      expect(
        find.descendant(
          of: find.byType(AppSplashOverlay),
          matching: find.byType(Material),
        ),
        findsWidgets,
      );
      expect(find.text('Tahu. Atur. Tabung.'), findsOneWidget);
      expect(find.text('by Akarcode Studio'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('Beranda'), findsOneWidget);
    },
  );
}
