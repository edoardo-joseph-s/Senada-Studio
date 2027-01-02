import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/state/app_state.dart';
import 'package:senada_studio/theme/app_theme.dart';

import 'fake_server.dart';

Future<AppState> pumpPage(
  WidgetTester tester,
  Widget page, {
  AppState? state,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool dark = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final app = (state ?? FakeServer().app)..termsShown = true;
  await tester.pumpWidget(
    AppScope(
      key: UniqueKey(),
      notifier: app,
      child: MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        home: page,
      ),
    ),
  );
  await settle(tester);
  return app;
}

/// Menunggu data dari server tiruan. `pumpAndSettle` tidak bisa dipakai selama
/// lingkaran memuat masih berputar.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump();
  }
}

/// Overflow melempar error, jadi cukup dirender di layar sempit, teks besar,
/// dan mode gelap.
Future<void> expectFits(
  WidgetTester tester,
  Widget page, {
  AppState? state,
}) async {
  state ??= FakeServer().app;
  for (final (width, scale, dark) in [
    (320.0, 1.0, false),
    (360.0, 1.3, true),
    (430.0, 1.0, false),
  ]) {
    await pumpPage(
      tester,
      page,
      state: state,
      size: Size(width, 800),
      textScale: scale,
      dark: dark,
    );
    expect(tester.takeException(), isNull, reason: 'lebar $width, x$scale');
  }
}

/// Gulir sampai terlihat, lalu tekan.
Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await settle(tester);
  await tester.pumpAndSettle();
}

/// Mengisi halaman Masuk yang sedang terbuka.
Future<void> signIn(WidgetTester tester, [String password = 'rahasia']) async {
  await tester.enterText(find.byType(TextField).first, 'raka@example.test');
  await tester.enterText(find.byType(TextField).last, password);
  await tester.pump();
  await tapText(tester, 'Masuk');
}
