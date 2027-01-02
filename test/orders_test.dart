import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/models/order.dart';
import 'package:senada_studio/pages/cancel_page.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/order_detail_page.dart';
import 'package:senada_studio/pages/refund_page.dart';
import 'package:senada_studio/pages/reschedule_page.dart';
import 'package:senada_studio/pages/ticket_page.dart';
import 'package:senada_studio/pages/write_review_page.dart';
import 'package:senada_studio/widgets/app_button.dart';
import 'package:senada_studio/widgets/app_tab_bar.dart';
import 'package:senada_studio/widgets/overlays.dart';

import 'fake_server.dart';
import 'helpers.dart';

void main() {
  late FakeServer server;
  setUp(() => server = FakeServer());

  Future<void> openOrders(
    WidgetTester tester, {
    bool history = false,
    Size size = const Size(390, 844),
  }) => pumpPage(
    tester,
    const MainPage(),
    state: server.app..openOrders(history: history),
    size: size,
  );

  Future<void> fillAccount(WidgetTester tester) async {
    await tapText(tester, 'Pilih bank');
    await tapText(tester, 'BCA');
    await tester.enterText(find.byType(TextField).first, '12ab34567890');
    await tester.enterText(find.byType(TextField).last, 'Raka Pratama');
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
  }

  testWidgets('riwayat dikelompokkan per bulan', (tester) async {
    await openOrders(tester);
    expect(find.text('SND-3012-112'), findsOneWidget);
    expect(find.text('SND-2012-041'), findsNothing);
    await tapText(tester, 'Riwayat');
    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Pesan Ulang'), findsOneWidget);
  });

  testWidgets('pesanan kosong dan belum masuk', (tester) async {
    server.bookings.clear();
    server.login.email = null;
    await openOrders(tester);
    await tapText(tester, 'Masuk');
    await signIn(tester);
    expect(find.text('Belum ada pesanan'), findsOneWidget);
    await tapText(tester, 'Riwayat');
    await tapText(tester, 'Cari Studio');
    expect(find.text('Jelajahi di Peta'), findsOneWidget);
  });

  testWidgets('ubah jadwal', (tester) async {
    await openOrders(tester);
    await tapText(tester, 'SND-3012-112');
    await tapText(tester, 'Ubah Jadwal');
    await tapText(tester, '19:00');
    expect(find.text('Pilih jam dulu'), findsOneWidget);
    await tapText(tester, '31');
    await tapText(tester, '14:00');
    expect(find.text('Kam, 31 Des'), findsOneWidget);
    await tapText(tester, 'Simpan Jadwal');
    await tapText(tester, 'Ya, Ubah');
    expect(find.text('Jadwal sudah diubah'), findsOneWidget);
    expect(server.changes.last.$1, 'POST /bookings/SND-3012-112/jadwal');
    expect(server.changes.last.$2, {'tanggal': '2026-12-31', 'jam': 14});
    await tapText(tester, 'Lihat Pesanan');
    expect(find.text('Kam, 31 Des 2026 · 14:00–16:00'), findsOneWidget);
  });

  testWidgets('batal dengan refund', (tester) async {
    await openOrders(tester);
    await tapText(tester, 'SND-3012-112');
    await tapText(tester, 'Batalkan Pesanan');
    await tapText(tester, 'Lanjut');
    await tapText(tester, 'Ajukan Refund');
    expect(server.changes.last.$1, isNot(endsWith('batal')));
    await fillAccount(tester);
    await tapText(tester, 'Ajukan Refund');
    expect(find.text('BCA •••• 7890 a.n. Raka Pratama'), findsOneWidget);
    await tapText(tester, 'Ya, Batalkan');
    expect(find.text('Pesanan dibatalkan'), findsOneWidget);
    expect(server.changes.last.$1, 'POST /bookings/SND-3012-112/batal');
    expect(server.changes.last.$2, {
      'alasan': 'Jadwal berubah',
      'rekening': {
        'bank': 'BCA',
        'nomor': '1234567890',
        'nama': 'Raka Pratama',
      },
    });
    expect(find.text('Rp499.500'), findsOneWidget);
    await tapText(tester, 'Lihat Riwayat');
    await tapText(tester, 'SND-3012-112');
    expect(find.text('Refund lagi diproses'), findsOneWidget);
  });

  testWidgets('isi rekening setelah studio membatalkan', (tester) async {
    final order = Order.fromJson(server.bookings[1]);
    await pumpPage(tester, OrderDetailPage(order), state: server.app);
    await tapText(tester, 'Isi Rekening');
    await fillAccount(tester);
    await tapText(tester, 'Kirim Rekening');
    expect(find.text('Rekening terkirim'), findsOneWidget);
    expect(find.text('Refund lagi diproses'), findsOneWidget);
  });

  testWidgets('batal sebelum bayar', (tester) async {
    final json = server.unpaid();
    await pumpPage(
      tester,
      OrderDetailPage(Order.fromJson(json)),
      state: server.app,
    );
    await tapText(tester, 'Batalkan Pesanan');
    await tapText(tester, 'Ya, Batalkan');
    expect(json['status'], 'dibatalkan');
    expect(server.app.showHistory, isTrue);
    await tester.pump(const Duration(minutes: 5));
  });

  testWidgets('tulis ulasan butuh bintang', (tester) async {
    await openOrders(tester, history: true);
    await tapText(tester, 'Tulis Ulasan');
    await tapText(tester, 'Kirim Ulasan');
    expect(server.bookings[2]['diulas'], isNull);
    await tester.tap(find.bySemanticsLabel('4 bintang'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Kirim Ulasan');
    await tapText(tester, 'Selesai');
    expect(server.changes.last.$2, {'bintang': 4, 'teks': '', 'foto': []});
    expect(find.text('Tulis Ulasan'), findsNothing);
  });

  testWidgets('muat di semua ukuran layar', (tester) async {
    server.unpaid();
    server.app.openOrders();
    await expectFits(tester, const MainPage(), state: server.app);
    server.app.openOrders(history: true);
    await expectFits(tester, const MainPage(), state: server.app);
    final orders = [for (final json in server.bookings) Order.fromJson(json)];
    final active = orders.first;
    for (final order in orders) {
      await expectFits(tester, OrderDetailPage(order), state: server.app);
    }
    for (final page in [
      TicketPage(active),
      ReschedulePage(active),
      CancelPage(active),
      RefundPage(active),
      RefundPage(orders[1]),
      WriteReviewPage(orders[2]),
    ]) {
      await expectFits(tester, page, state: server.app);
    }
    await tester.pump(const Duration(minutes: 5));
  });

  testWidgets('tombol kartu rata kanan dan pesan kosong di tengah', (
    tester,
  ) async {
    // Font tes lebih lebar dari Figtree, di layar 390 tombolnya turun baris.
    await openOrders(tester, size: const Size(500, 844));
    final button = find.widgetWithText(AppButton, 'Lihat E-Ticket');
    expect(tester.getRect(button).right, closeTo(500 - 20 - 16, 2));

    server.bookings.clear();
    server.app.touch();
    await openOrders(tester);
    final empty = tester.getRect(find.byType(EmptyState));
    final tabs = tester.getRect(find.text('Riwayat')).bottom;
    final bar = tester.getRect(find.byType(AppTabBar)).top;
    expect(empty.top - tabs, greaterThan(80));
    expect(bar - empty.bottom, greaterThan(80));
  });
}
