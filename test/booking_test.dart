import 'package:flutter_test/flutter_test.dart';
import 'package:senada_studio/models/dates.dart';
import 'package:senada_studio/models/order.dart';
import 'package:senada_studio/models/studio.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/payment_page.dart';
import 'package:senada_studio/pages/schedule_page.dart';

import 'fake_server.dart';
import 'helpers.dart';

void main() {
  const studio = Studio(id: 'akustika', name: 'Akustika Space');
  late FakeServer server;
  setUp(() => server = FakeServer());

  test('harga dan tanggal sesuai design', () {
    final rules = Rules.fromJson(server.aturan);
    expect(rules.priceOf(150000).total, 340000);
    expect(rules.priceOf(225000).total, 506500);
    expect(DateTime(2026, 12, 27).longLabel, 'Minggu, 27 Des 2026');
    expect(timeRangeOf(DateTime(2026, 12, 27, 14), 2), '14:00–16:00');
  });

  test('waktu server selalu tampil dalam WIB', () {
    expect(
      wib(DateTime.utc(2026, 12, 26, 18, 30).millisecondsSinceEpoch),
      DateTime(2026, 12, 27, 1, 30),
    );
  });

  test('sesi selalu dua jam yang kosong', () {
    final day = DaySchedule.fromJson({
      'buka': 10,
      'tutup': 22,
      'durasiJam': 2,
      'rooms': [
        {
          'id': 'a',
          'penuh': [10, 11, 17, 19, 20],
          'jamMulai': [12, 13, 14, 15],
        },
      ],
    });
    int? start(int hour, {Order? moving}) =>
        day.sessionStart('a', hour, moving: moving);
    expect(start(10), isNull);
    expect(start(14), 14);
    // 17:00 penuh, jadi mundur satu jam.
    expect(start(16), 15);
    expect(start(21), isNull);
    // Jam pesanan yang mau dipindah dihitung kosong.
    final mine = Order.fromJson(
      server.booking('SND-1', 'kemang', ms(2026, 12, 27, 19)),
    );
    expect(start(19, moving: mine), 19);
    expect(start(21, moving: mine), 20);
  });

  testWidgets('pilih jadwal sampai pembayaran berhasil', (tester) async {
    await pumpPage(tester, const MainPage(), state: server.app);
    await tapText(tester, 'Akustika Space');
    await tapText(tester, 'Pilih Jadwal');
    expect(find.text('Pilih jam dulu'), findsOneWidget);
    await tapText(tester, '14:00');
    expect(find.text('Rp340.000'), findsNWidgets(2));
    await tapText(tester, 'Lanjut');
    expect(find.textContaining('Sesinya sudah dekat'), findsOneWidget);
    await tapText(tester, 'Ya, Buat Kode QR');
    expect(find.text('Batas bayar: 27 Des 2026, 09:46'), findsOneWidget);
    expect(find.bySemanticsLabel('Kode QR pembayaran'), findsOneWidget);
    // Uangnya masuk, lalu server mengabari.
    server.setStatus(server.bookings.last, 'aktif');
    await settle(tester);
    expect(find.text('Pembayaran berhasil'), findsOneWidget);
    expect(find.text('SND-2712-084'), findsOneWidget);
    await tapText(tester, 'Kembali ke Beranda');
    expect(find.text('Jelajahi di Peta'), findsOneWidget);
  });

  testWidgets('harga mengikuti room yang dipilih', (tester) async {
    await pumpPage(tester, const SchedulePage(studio), state: server.app);
    await tapText(tester, 'Room 2');
    await tapText(tester, '10:00');
    expect(find.text('Rp506.500'), findsNWidgets(2));
    expect(find.text('VIP Room · Room 2'), findsOneWidget);
  });

  testWidgets('slot keburu diambil orang lain', (tester) async {
    await pumpPage(tester, const SchedulePage(studio), state: server.app);
    await tapText(tester, '14:00');
    await tapText(tester, 'Lanjut');
    server.full['akustika/room-1/2026-12-27']!.add(14);
    await tapText(tester, 'Ya, Buat Kode QR');
    expect(find.text('Slot ini baru saja terisi'), findsOneWidget);
    await tapText(tester, 'Pilih Jam Lain');
    expect(find.text('Pilih jam dulu'), findsOneWidget);
  });

  testWidgets('akun yang diblokir tidak bisa memesan', (tester) async {
    server.blocked = 'promosi berulang';
    await pumpPage(tester, const MainPage(), state: server.app);
    await tapText(tester, 'Akustika Space');
    await tapText(tester, 'Pilih Jadwal');
    expect(find.text('Akunmu lagi diblokir'), findsOneWidget);
    expect(find.textContaining('promosi berulang'), findsOneWidget);
    await tapText(tester, 'Kirim Pesan');
    expect(find.text('Kirim Pertanyaan'), findsOneWidget);
  });

  testWidgets('waktu bayar habis setelah lima menit', (tester) async {
    final order = Order.fromJson(server.unpaid());
    await pumpPage(tester, PaymentPage(order), state: server.app);
    expect(find.text('05:00'), findsOneWidget);
    server.now = server.now.add(const Duration(seconds: 28));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('04:32'), findsOneWidget);
    server.now = server.now.add(const Duration(minutes: 5));
    await tester.pump(const Duration(minutes: 5));
    await settle(tester);
    expect(find.text('Waktu bayar habis'), findsOneWidget);
    await tapText(tester, 'Sudah terlanjur bayar?');
    server.bookings.last['bayarTelat'] = {'status': 'dicek'};
    server.app.touch();
    await settle(tester);
    expect(find.text('Pembayaranmu lagi dicek'), findsOneWidget);
  });

  testWidgets('QR gagal dimuat bisa dicoba lagi', (tester) async {
    final order = Order.fromJson(server.unpaid());
    await pumpPage(tester, const MainPage(), state: server.app);
    server.offline = true;
    await pumpPage(tester, PaymentPage(order), state: server.app);
    expect(find.text('Kode QR gagal dimuat'), findsOneWidget);
    server.offline = false;
    await tester.tap(find.text('Coba Lagi'));
    await settle(tester);
    expect(find.bySemanticsLabel('Kode QR pembayaran'), findsOneWidget);
    server.setStatus(server.bookings.last, 'aktif');
    await settle(tester);
    await tester.pump(const Duration(minutes: 5));
  });

  testWidgets('kalender menutup tanggal di luar tujuh hari', (tester) async {
    await pumpPage(tester, const SchedulePage(studio), state: server.app);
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
    await expectFits(tester, const SchedulePage(studio), state: server.app);
    final json = server.unpaid();
    final order = Order.fromJson(json);
    for (final status in ['belum_bayar', 'aktif', 'kedaluwarsa']) {
      server.setStatus(json, status);
      await expectFits(tester, PaymentPage(order), state: server.app);
    }
    json['bayarTelat'] = {'status': 'dicek'};
    server.app.touch();
    await expectFits(tester, PaymentPage(order), state: server.app);
    await tester.pump(const Duration(minutes: 5));
  });
}
