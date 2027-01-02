import 'package:flutter_test/flutter_test.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/notifications_page.dart';
import 'package:senada_studio/widgets/app_tab_bar.dart';

import 'fake_server.dart';
import 'helpers.dart';

void main() {
  late FakeServer server;
  setUp(() => server = FakeServer());

  Future<void> openFavorites(WidgetTester tester) => pumpPage(
    tester,
    const MainPage(),
    state: server.app..selectTab(AppTab.favorites),
  );

  testWidgets('hapus favorit bisa diurungkan', (tester) async {
    await openFavorites(tester);
    await tester.tap(
      find.bySemanticsLabel('Hapus Akustika Space dari Favorit'),
    );
    await settle(tester);
    await tester.pumpAndSettle();
    expect(server.profile['favorit'], hasLength(3));
    await tapText(tester, 'Urungkan');
    expect(server.profile['favorit'], contains('akustika'));
    expect(find.text('Akustika Space'), findsOneWidget);
  });

  testWidgets('urutkan favorit', (tester) async {
    await openFavorites(tester);
    double y(String price) => tester.getTopLeft(find.text(price)).dy;
    expect(y('Rp150.000'), lessThan(y('Rp120.000')));
    await tapText(tester, 'Termurah');
    expect(y('Rp120.000'), lessThan(y('Rp150.000')));
  });

  testWidgets('favorit kosong dan belum masuk', (tester) async {
    (server.profile['favorit'] as List).clear();
    server.login.email = null;
    await openFavorites(tester);
    await tapText(tester, 'Masuk');
    await signIn(tester);
    expect(find.text('Belum ada favorit'), findsOneWidget);
  });

  testWidgets('notifikasi membuka halaman terkait', (tester) async {
    await pumpPage(tester, const MainPage(), state: server.app);
    await tester.tap(find.bySemanticsLabel('Notifikasi'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Belum dibaca')), findsOneWidget);
    await tapText(tester, 'Booking dibatalkan studio');
    expect(find.text('Isi Rekening Refund'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Booking kamu 3 hari lagi');
    expect(find.text('Detail Pesanan'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.bySemanticsLabel('Kembali'));
      await tester.pumpAndSettle();
    }
    expect(server.notices.first['dibaca'], isTrue);
  });

  testWidgets('muat di semua ukuran layar', (tester) async {
    server.app.selectTab(AppTab.favorites);
    await expectFits(tester, const MainPage(), state: server.app);
    await expectFits(tester, const NotificationsPage(), state: server.app);
  });
}
