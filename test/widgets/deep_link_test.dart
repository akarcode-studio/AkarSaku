import 'package:akarsaku/features/capture/capture_bottom_sheet.dart';
import 'package:akarsaku/router/app_router.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  testWidgets('deep link /capture membuka Catat Cepat di atas Hari Ini', (
    tester,
  ) async {
    final c = await pumpApp(tester);
    expect(find.byType(CaptureBottomSheet), findsNothing);

    c.read(routerProvider).go(AppRoutes.capture);
    await tester.pumpAndSettle();

    expect(find.byType(CaptureBottomSheet), findsOneWidget);
    expect(find.text('Jatah Harian'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
