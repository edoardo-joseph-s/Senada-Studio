import 'package:flutter_test/flutter_test.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/notifications_page.dart';
import 'package:senada_studio/state/app_state.dart';
import 'package:senada_studio/widgets/app_tab_bar.dart';

import 'helpers.dart';

void main() {
  late AppState app;
  setUp(
    () =>
        app = AppState(clock: () => DateTime(2026, 12, 27, 9, 41))
          ..selectTab(AppTab.favorites),
  );
  tearDown(() => app.dispose());

  testWidgets('hapus favorit bisa diurungkan', (tester) async {
    await pumpPage(tester, const MainPage(), state: app);
    await tester.tap(
      find.bySemanticsLabel('Hapus Akustika Space dari Favorit'),
    );
    await tester.pumpAndSettle();
    expect(app.saved, hasLength(3));
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(app.saved, hasLength(4));
  });

  testWidgets('urutkan favorit', (tester) async {
    await pumpPage(tester, const MainPage(), state: app);
    double y(String price) => tester.getTopLeft(find.text(price)).dy;
    expect(y('Rp150.000'), lessThan(y('Rp120.000')));
    await tapText(tester, 'Termurah');
    expect(y('Rp120.000'), lessThan(y('Rp150.000')));
  });

  testWidgets('favorit kosong dan belum masuk', (tester) async {
    app.saved.clear();
    app.signedIn = false;
    await pumpPage(tester, const MainPage(), state: app);
    await tapText(tester, 'Masuk');
    expect(find.text('Belum ada favorit'), findsOneWidget);
  });

  testWidgets('notifikasi membuka halaman terkait', (tester) async {
    await pumpPage(tester, const NotificationsPage(), state: app);
    expect(find.bySemanticsLabel(RegExp('Belum dibaca')), findsOneWidget);
    await tapText(tester, 'Booking kamu 3 hari lagi');
    expect(find.text('Detail Pesanan'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Belum dibaca')), findsNothing);
    await tapText(tester, 'Booking dibatalkan studio');
    expect(find.text('Isi Rekening Refund'), findsOneWidget);
  });

  testWidgets('muat di semua ukuran layar', (tester) async {
    await expectFits(tester, const MainPage(), state: app);
    await expectFits(tester, const NotificationsPage(), state: app);
  });
}
