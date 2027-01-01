import 'package:flutter_test/flutter_test.dart';
import 'package:senada_studio/data/sample_studios.dart';
import 'package:senada_studio/models/dates.dart';
import 'package:senada_studio/models/order.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/payment_page.dart';
import 'package:senada_studio/pages/schedule_page.dart';
import 'package:senada_studio/state/app_state.dart';

import 'helpers.dart';

void main() {
  const studio = SampleStudios.akustika;
  final today = DateTime(2026, 12, 27);
  late DateTime now;
  late AppState app;

  setUp(() {
    now = DateTime(2026, 12, 27, 9, 41);
    app = AppState(clock: () => now);
  });
  tearDown(() => app.dispose());

  Order book([int hour = 14]) =>
      app.createOrder(studio, 'Room 1', today.add(Duration(hours: hour)), '');

  test('harga dan tanggal sesuai design', () {
    expect(const Pricing(150000).total, 340000);
    expect(const Pricing(225000).total, 506500);
    expect(today.longLabel, 'Minggu, 27 Des 2026');
    expect(timeRangeFrom(DateTime(2026, 12, 27, 14)), '14:00–16:00');
  });

  test('sesi selalu dua jam yang kosong', () {
    int? start(int hour) => app.sessionStart(studio, 'Room 1', today, hour);
    expect(start(10), isNull);
    expect(start(14), 14);
    // 17:00 penuh dan 22:00 tutup, jadi mundur satu jam.
    expect(start(16), 15);
    expect(start(21), 20);
    book();
    expect(start(14), isNull);
    expect(app.sessionStart(studio, 'Room 2', today, 14), 14);
  });

  test('slot yang sama tidak bisa dipesan dua kali', () {
    book();
    expect(book, throwsA(BookingError.slotTaken));
    app.blocked = true;
    expect(() => book(18), throwsA(BookingError.blocked));
  });

  test('bayar telat aktif lagi cuma kalau slotnya masih kosong', () {
    final late = book();
    app.setStatus(late, OrderStatus.expired);
    final other = book();
    app.setStatus(late, OrderStatus.checking);
    app.checkLatePayment(late);
    expect(late.status, OrderStatus.cancelled);
    expect(late.refund!.amount, 340000);
    app.setStatus(late, OrderStatus.checking);
    app.setStatus(other, OrderStatus.expired);
    app.checkLatePayment(late);
    expect(late.status, OrderStatus.active);
  });

  testWidgets('pilih jadwal sampai pembayaran berhasil', (tester) async {
    await pumpPage(tester, const MainPage(), state: app);
    await tapText(tester, 'Akustika Space');
    await tapText(tester, 'Pilih Jadwal');
    expect(find.text('Pilih jam dulu'), findsOneWidget);
    await tapText(tester, '14:00');
    expect(find.text('Rp340.000'), findsNWidgets(2));
    await tapText(tester, 'Lanjut');
    expect(find.textContaining('Sesinya hari ini'), findsOneWidget);
    await tester.tap(find.text('Ya, Buat Kode QR'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Batas bayar: 27 Des 2026, 09:46'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Kode QR pembayaran'));
    await tester.pump();
    expect(find.text('Pembayaran berhasil'), findsOneWidget);
    expect(find.text('SND-2712-084'), findsOneWidget);
    await tapText(tester, 'Kembali ke Beranda');
    expect(find.text('Jelajahi di Peta'), findsOneWidget);
  });

  testWidgets('slot keburu diambil orang lain', (tester) async {
    await pumpPage(tester, const SchedulePage(studio), state: app);
    await tapText(tester, '14:00');
    await tapText(tester, 'Lanjut');
    final other = book();
    await tapText(tester, 'Ya, Buat Kode QR');
    expect(find.text('Slot ini baru saja terisi'), findsOneWidget);
    await tapText(tester, 'Pilih Jam Lain');
    expect(find.text('Pilih jam dulu'), findsOneWidget);
    app.setStatus(other, OrderStatus.expired);
  });

  testWidgets('waktu bayar habis setelah lima menit', (tester) async {
    final order = book();
    await pumpPage(tester, PaymentPage(order), state: app);
    await tester.pump();
    expect(find.text('05:00'), findsOneWidget);
    now = now.add(const Duration(seconds: 28));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('04:32'), findsOneWidget);
    await tester.pump(paymentWindow);
    expect(find.text('Waktu bayar habis'), findsOneWidget);
    await tapText(tester, 'Sudah terlanjur bayar?');
    await tapText(tester, 'Cek Status');
    expect(find.text('Pembayaran berhasil'), findsOneWidget);
  });

  testWidgets('QR gagal dimuat bisa dicoba lagi', (tester) async {
    var calls = 0;
    final order = book();
    await pumpPage(
      tester,
      PaymentPage(
        order,
        loadQr: () async {
          if (calls++ == 0) throw Exception('offline');
        },
      ),
      state: app,
    );
    await tester.pump();
    expect(find.text('Kode QR gagal dimuat'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    await tester.pump();
    expect(find.bySemanticsLabel('Kode QR pembayaran'), findsOneWidget);
    app.setStatus(order, OrderStatus.expired);
  });

  testWidgets('kalender menutup tanggal di luar tujuh hari', (tester) async {
    await pumpPage(tester, const SchedulePage(studio), state: app);
    await tester.tap(find.bySemanticsLabel('Bulan berikutnya'));
    await tester.pumpAndSettle();
    await tapText(tester, '4');
    await tapText(tester, '14:00');
    expect(find.textContaining('27 Des 2026'), findsOneWidget);
    await tapText(tester, '3');
    await tapText(tester, '14:00');
    expect(find.text('Minggu, 3 Jan 2027'), findsOneWidget);
  });

  testWidgets('muat di semua ukuran layar', (tester) async {
    await expectFits(tester, const SchedulePage(studio), state: app);
    final order = book();
    for (final status in [
      OrderStatus.unpaid,
      OrderStatus.active,
      OrderStatus.checking,
      OrderStatus.expired,
    ]) {
      app.setStatus(order, status);
      await expectFits(tester, PaymentPage(order), state: app);
    }
  });
}
