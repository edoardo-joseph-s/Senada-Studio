import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/admin/csv.dart';

import 'fake_panel.dart';

void main() {
  testWidgets('batal booking berbayar mengembalikan biaya kalau salah studio', (
    tester,
  ) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/booking/SND-2712-084',
    );
    await tap(tester, find.text('Batalkan dan Refund'));
    expect(inDialog(find.text('Rp333.000')), findsOneWidget);
    await tap(tester, find.text('Studio tutup atau alat rusak'));
    expect(inDialog(find.text('Rp340.000')), findsNWidgets(2));
    await tap(tester, find.text('Batalkan Booking'));
    final (path, body) = panel.changes.single;
    expect(path, 'POST /panel/tim/bookings/SND-2712-084/batal');
    expect(body, {'alasan': 'Studio tutup atau alat rusak'});
  });

  testWidgets('ubah jadwal cuma menawarkan jam kosong', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.support,
      path: '/booking/SND-2712-091',
    );
    await tap(tester, find.text('Ubah Jadwal'));
    // Jam 10 sudah lewat, jadi yang pertama jam 16.
    expect(inDialog(find.text('16:00')), findsOneWidget);
    await tap(tester, find.text('Simpan Jadwal'));
    final (path, body) = panel.changes.single;
    expect(path, endsWith('/SND-2712-091/jadwal'));
    expect(body, {'tanggal': '2026-12-27', 'jam': 16});
  });

  testWidgets('refund yang rekeningnya beda belum bisa dikirim', (
    tester,
  ) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.finance,
      path: '/refund/SND-2912-030',
    );
    expect(find.text('Nama pemilik rekening beda.'), findsOneWidget);
    expect(find.text('Proses Refund'), findsNothing);

    await tap(tester, find.textContaining('Menunggu (1)'));
    await tap(tester, find.text('Proses Refund'));
    await tap(tester, find.text('Kirim Refund'));
    final (path, body) = panel.changes.single;
    expect(path, endsWith('/SND-2812-022/refund'));
    expect(body, {'aksi': 'kirim'});
  });

  testWidgets('pencairan butuh kata sandi dan melewati rekening bermasalah', (
    tester,
  ) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.finance,
      path: '/pencairan',
    );
    panel.replies['POST /panel/tim/pencairan'] = (
      200,
      [
        {'studioId': 'akustika', 'id': 'cair-2', 'dibayar': 1080000},
      ],
    );
    await tap(tester, find.text('Setujui Pencairan'));
    expect(find.text('Setujui pencairan Rp1.080.000?'), findsOneWidget);
    final password = inDialog(find.byType(TextField));
    await tester.enterText(password, 'salah');
    await tester.pump();
    await tap(tester, find.text('Setujui'));
    expect(panel.changes, isEmpty);

    await tap(tester, find.text('Setujui Pencairan'));
    await tester.enterText(password, 'benar');
    await tester.pump();
    await tap(tester, find.text('Setujui'));
    expect(panel.changes.single.$2, {
      'studio': [
        {'studioId': 'akustika', 'dibayar': 1080000},
      ],
    });
    // Nomor lengkapnya ada di riwayat supaya bisa ditransfer.
    await tap(tester, find.text('Akustika Space'));
    expect(find.textContaining('1234567890'), findsOneWidget);
  });

  testWidgets('pembayaran telat bisa diaktifkan lagi', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/pembayaran/SND-2712-088',
    );
    await tap(tester, find.text('Simpan Keputusan'));
    expect(panel.changes.single.$2, {'keputusan': 'aktifkan'});
  });

  testWidgets('peran yang cuma melihat nggak bisa mengubah', (tester) async {
    await pumpPanel(
      tester,
      role: PanelRole.finance,
      path: '/booking/SND-2712-084',
    );
    expect(find.textContaining('cuma bisa melihat'), findsOneWidget);
    await tap(tester, find.text('Batalkan dan Refund'));
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('peran tanpa akses dihentikan di alamat langsung', (
    tester,
  ) async {
    await pumpPanel(tester, role: PanelRole.partner, path: '/refund');
    expect(find.text('Peranmu nggak bisa membuka halaman ini'), findsOneWidget);
  });

  testWidgets('penolakan server tampil dan dialognya bisa dicoba lagi', (
    tester,
  ) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/booking/SND-2712-084',
    );
    panel.replies['POST /panel/tim/bookings/SND-2712-084/tiket'] = (
      409,
      const {'error': 'Status booking ini sudah berubah.'},
    );
    await tap(tester, find.text('Kirim Ulang E-Ticket'));
    expect(find.text('Status booking ini sudah berubah.'), findsOneWidget);
    expect(find.text('E-ticket dikirim ulang'), findsNothing);
  });

  test('CSV aman dari kutip dan rumus', () {
    expect(
      csvOf([
        ['=1+1', 'a "b"', -5],
      ]),
      '"\'=1+1","a ""b""","-5"',
    );
  });

  fits(PanelRole.admin, [
    '/',
    '/booking',
    '/booking/SND-2712-091',
    '/booking/SND-2612-038',
    '/booking/tidak-ada',
    '/pembayaran',
    '/pembayaran/SND-2712-088',
    '/refund',
    '/refund/SND-2212-011',
    '/pencairan',
    '/cari?q=Raka',
  ]);
}
