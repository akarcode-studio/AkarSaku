import 'package:akarsaku/core/state/akarsaku_ui_state.dart';
import 'package:akarsaku/core/theme/app_theme.dart';
import 'package:akarsaku/features/wallet/wallet_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WalletCardModel _w(String id, {int balance = 100000, int? limit}) =>
    WalletCardModel(
      id: id,
      name: 'Kartu $id',
      subtitle: limit == null ? 'Bank' : 'Kartu Kredit',
      type: limit == null ? 'bank' : 'cc',
      maskedNumber: '•••• 1234',
      expiry: 'ACTIVE',
      balance: balance,
      completeness: 0,
      gradient: const [Colors.black, Colors.blueGrey],
      isCreditCard: limit != null,
      creditLimit: limit,
    );

void main() {
  testWidgets('hanya tumpukan kartu yang scroll; header tetap', (t) async {
    AppTheme.useGoogleFonts = false;
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final state = AkarSakuUiState();
    state.wallets.addAll([
      for (var i = 0; i < 7; i++) _w('$i'),
      _w('cc', balance: -1499367, limit: 20000000),
    ]);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WalletScreen(state: state)),
      ),
    );

    final header = find.text('TOTAL NET WORTH');
    final headerY = t.getTopLeft(header).dy;
    final firstCardY = t.getTopLeft(find.text('Kartu 0')).dy;

    await t.drag(find.text('Kartu 3'), const Offset(0, -300));
    await t.pumpAndSettle();

    expect(t.getTopLeft(header).dy, headerY);
    expect(t.getTopLeft(find.text('Kartu 0')).dy, lessThan(firstCardY));
    expect(t.takeException(), isNull);
  });

  testWidgets('kartu kredit menampilkan sisa limit', (t) async {
    AppTheme.useGoogleFonts = false;
    final state = AkarSakuUiState();
    state.wallets.add(_w('cc', balance: -1499367, limit: 20000000));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WalletScreen(state: state)),
      ),
    );
    expect(find.textContaining('Sisa limit'), findsOneWidget);
    expect(find.textContaining('18.500.633'), findsOneWidget);
  });

  testWidgets('kartu sedikit lebih renggang; tap tetap membuka', (t) async {
    AppTheme.useGoogleFonts = false;
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    final state = AkarSakuUiState();
    state.wallets.addAll([_w('0'), _w('1'), _w('2')]);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WalletScreen(state: state)),
      ),
    );

    final gap =
        t.getTopLeft(find.text('Kartu 1')).dy -
        t.getTopLeft(find.text('Kartu 0')).dy;
    expect(gap, greaterThan(64));

    await t.tap(find.text('Kartu 2'));
    await t.pumpAndSettle();
    expect(
      t.getTopLeft(find.text('Kartu 2')).dy,
      lessThan(t.getTopLeft(find.text('Kartu 0')).dy),
    );
    expect(t.takeException(), isNull);
  });
}
