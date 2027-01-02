import 'package:flutter_test/flutter_test.dart';
import 'package:senada_studio/main.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/receipt_page.dart';
import 'package:senada_studio/models/order.dart';

import 'fake_server.dart';
import 'helpers.dart';

void main() {
  testWidgets('tautan studio membuka studionya di atas Beranda', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue =
        'senada://buka/studio/akustika';
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final server = FakeServer()..app.termsShown = true;
    await tester.pumpWidget(SenadaApp(state: server.app));
    await settle(tester);
    expect(find.text('Dikelola oleh Kelola sendiri'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MainPage), findsOneWidget);

    // Aplikasinya sudah terbuka waktu tautannya ditekan.
    await tester.binding.handlePushRoute('senada://buka/studio/akustika');
    await settle(tester);
    expect(find.text('Dikelola oleh Kelola sendiri'), findsOneWidget);
  });

  testWidgets('akun Google dihapus tanpa kata sandi', (tester) async {
    final server = FakeServer()..login.email = null;
    await pumpPage(tester, const MainPage(), state: server.app);
    await tapText(tester, 'Profil');
    await tapText(tester, 'Masuk');
    await tapText(tester, 'Masuk dengan Google');
    await tapText(tester, 'Hapus Akun');
    expect(find.text('Kata Sandi'), findsNothing);
    await tapText(tester, 'Hapus Akun Permanen');
    expect(server.login.googleConfirms, 1);
    expect(server.changes, contains(('DELETE /akun', null)));
  });

  testWidgets('struk muat di semua ukuran layar', (tester) async {
    final server = FakeServer();
    final order = server.bookings.firstWhere((b) => b['dibayarPada'] != null);
    await expectFits(
      tester,
      ReceiptPage(Order.fromJson(order)),
      state: server.app,
    );
  });
}
