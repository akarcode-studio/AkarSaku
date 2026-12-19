import 'package:akarsaku/core/state/akarsaku_ui_state.dart';
import 'package:akarsaku/core/theme/akarsaku_theme.dart';
import 'package:akarsaku/core/theme/app_theme.dart';
import 'package:akarsaku/features/shell/akarsaku_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'AkarSakuShell v1.6.0 merender semua 4 tab & FAB tanpa overflow',
    (tester) async {
      AppTheme.useGoogleFonts = false;
      final state = AkarSakuUiState();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        ListenableBuilder(
          listenable: state,
          builder: (_, _) => MaterialApp(
            theme: AkarSakuTheme.build(
              isDark: state.isDark,
              accent: state.accent,
            ),
            home: AkarSakuShell(state: state),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AkarSakuShell), findsOneWidget);
      // Pindah ke tab Dompet, Komitmen, Bedah
      for (final label in ['Dompet', 'Komitmen', 'Bedah', 'Hari Ini']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    },
  );
}
