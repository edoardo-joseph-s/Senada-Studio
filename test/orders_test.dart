import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/data/sample_studios.dart';
import 'package:senada_studio/models/order.dart';
import 'package:senada_studio/pages/cancel_page.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/order_detail_page.dart';
import 'package:senada_studio/pages/refund_page.dart';
import 'package:senada_studio/pages/reschedule_page.dart';
import 'package:senada_studio/pages/ticket_page.dart';
import 'package:senada_studio/pages/write_review_page.dart';
import 'package:senada_studio/state/app_state.dart';
import 'package:senada_studio/widgets/app_button.dart';
import 'package:senada_studio/widgets/app_tab_bar.dart';
import 'package:senada_studio/widgets/overlays.dart';

import 'helpers.dart';

void main() {
  late DateTime now;
  late AppState app;
  late Order active;

  setUp(() {
    now = DateTime(2026, 12, 27, 9, 41);
    app = AppState(clock: () => now)..openOrders();
    active = app.orders.first;
  });
  tearDown(() => app.dispose());

  Future<void> fillAccount(WidgetTester tester) async {
    await tapText(tester, 'Pilih bank');
    await tapText(tester, 'BCA');
    await tester.enterText(find.byType(TextField).first, '12ab34567890');
    await tester.enterText(find.byType(TextField).last, 'Raka Pratama');
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
  }

  test('ubah jadwal dan batal cuma sampai H-1', () {
    expect(active.canChange(DateTime(2026, 12, 29, 23, 59)), isTrue);
    expect(active.canChange(DateTime(2026, 12, 30)), isFalse);
    now = DateTime(2026, 12, 30, 8);
    expect(
      () => app.reschedule(active, DateTime(2026, 12, 31, 14)),
      throwsA(BookingError.slotTaken),
    );
  });

  test('slot sendiri boleh dipakai lagi waktu ubah jadwal', () {
    final day = DateTime(2026, 12, 30);
    int? start({Order? moving}) => app.sessionStart(
      SampleStudios.kemang,
      'Room 3',
      day,
      19,
      moving: moving,
    );
    expect(start(), isNull);
    expect(start(moving: active), 19);
  });

  testWidgets('riwayat dikelompokkan per bulan', (tester) async {
    await pumpPage(tester, const MainPage(), state: app);
    expect(find.text('SND-3012-112'), findsOneWidget);
    expect(find.text('SND-2012-041'), findsNothing);
    await tapText(tester, 'Riwayat');
    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Pesan Ulang'), findsOneWidget);
  });

  testWidgets('pesanan kosong dan belum masuk', (tester) async {
    app.orders.clear();
    app.signedIn = false;
    await pumpPage(tester, const MainPage(), state: app);
    await tapText(tester, 'Masuk');
    expect(find.text('Belum ada pesanan'), findsOneWidget);
    await tapText(tester, 'Riwayat');
    await tapText(tester, 'Cari Studio');
    expect(find.text('Jelajahi di Peta'), findsOneWidget);
  });

  testWidgets('ubah jadwal', (tester) async {
    await pumpPage(tester, const MainPage(), state: app);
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
    expect(active.start, DateTime(2026, 12, 31, 14));
    await tapText(tester, 'Lihat Pesanan');
    expect(find.text('Kam, 31 Des 2026 · 14:00–16:00'), findsOneWidget);
  });

  testWidgets('batal dengan refund', (tester) async {
    await pumpPage(tester, const MainPage(), state: app);
    await tapText(tester, 'SND-3012-112');
    await tapText(tester, 'Batalkan Pesanan');
    await tapText(tester, 'Lanjut');
    await tapText(tester, 'Ajukan Refund');
    expect(active.status, OrderStatus.active);
    await fillAccount(tester);
    await tapText(tester, 'Ajukan Refund');
    expect(find.text('BCA •••• 7890 a.n. Raka Pratama'), findsOneWidget);
    await tapText(tester, 'Ya, Batalkan');
    expect(find.text('Pesanan dibatalkan'), findsOneWidget);
    expect(active.refund!.amount, 499500);
    expect(active.refund!.account!.number, '1234567890');
    await tapText(tester, 'Lihat Riwayat');
    await tapText(tester, 'SND-3012-112');
    expect(find.text('Refund lagi diproses'), findsOneWidget);
  });

  testWidgets('isi rekening setelah studio membatalkan', (tester) async {
    final order = app.orders[1];
    await pumpPage(tester, OrderDetailPage(order), state: app);
    await tapText(tester, 'Isi Rekening');
    await fillAccount(tester);
    await tapText(tester, 'Kirim Rekening');
    expect(find.text('Rekening terkirim'), findsOneWidget);
    expect(find.text('Refund lagi diproses'), findsOneWidget);
    expect(order.refund!.amount, order.pricing.total);
  });

  testWidgets('batal sebelum bayar', (tester) async {
    final order = app.createOrder(
      SampleStudios.akustika,
      'Room 1',
      DateTime(2026, 12, 27, 14),
      '',
    );
    await pumpPage(tester, OrderDetailPage(order), state: app);
    await tapText(tester, 'Batalkan Pesanan');
    await tapText(tester, 'Ya, Batalkan');
    expect(order.status, OrderStatus.cancelled);
    expect(order.refund, isNull);
    expect(app.showHistory, isTrue);
  });

  testWidgets('tulis ulasan butuh bintang', (tester) async {
    app.openOrders(history: true);
    await pumpPage(tester, const MainPage(), state: app);
    await tapText(tester, 'Tulis Ulasan');
    await tapText(tester, 'Kirim Ulasan');
    expect(app.orders[2].review, isNull);
    await tester.tap(find.bySemanticsLabel('4 bintang'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Kirim Ulasan');
    await tapText(tester, 'Selesai');
    expect(app.orders[2].review!.stars, 4);
    expect(find.text('Tulis Ulasan'), findsNothing);
  });

  testWidgets('muat di semua ukuran layar', (tester) async {
    app.createOrder(
      SampleStudios.akustika,
      'Room 1',
      DateTime(2026, 12, 27, 14),
      '',
    );
    await expectFits(tester, const MainPage(), state: app);
    app.openOrders(history: true);
    await expectFits(tester, const MainPage(), state: app);
    for (final order in app.orders) {
      await expectFits(tester, OrderDetailPage(order), state: app);
    }
    for (final page in [
      TicketPage(active),
      ReschedulePage(active),
      CancelPage(active),
      RefundPage(active),
      RefundPage(app.orders[1]),
      WriteReviewPage(app.orders[2]),
    ]) {
      await expectFits(tester, page, state: app);
    }
    app.setStatus(app.orders.last, OrderStatus.expired);
  });

  testWidgets('tombol kartu rata kanan dan pesan kosong di tengah', (
    tester,
  ) async {
    // Font tes lebih lebar dari Figtree, di layar 390 tombolnya turun baris.
    await pumpPage(
      tester,
      const MainPage(),
      state: app,
      size: const Size(500, 844),
    );
    final button = find.widgetWithText(AppButton, 'Lihat E-Ticket');
    expect(tester.getRect(button).right, closeTo(500 - 20 - 16, 2));

    app.orders.clear();
    await pumpPage(tester, const MainPage(), state: app);
    final empty = tester.getRect(find.byType(EmptyState));
    final tabs = tester.getRect(find.text('Riwayat')).bottom;
    final bar = tester.getRect(find.byType(AppTabBar)).top;
    expect(empty.top - tabs, greaterThan(80));
    expect(bar - empty.bottom, greaterThan(80));
  });
}
