import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';

import 'fake_panel.dart';

void main() {
  const checkIn = 'POST /panel/studio/akustika/checkin';

  testWidgets('resepsionis memulai sesi dari kode', (tester) async {
    final panel = FakePanel(PanelRole.reception);
    panel.replies[checkIn] = (
      200,
      {'masalah': null, 'booking': panel.bookings.first},
    );
    await pumpPanel(tester, server: panel, path: '/check-in');
    expect(find.text('Nyalakan Kamera'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).last, 'SND-2712-084');
    await tap(tester, find.text('Cek'));
    expect(find.text('Nyalakan Kamera'), findsNothing);
    await tap(tester, find.text('Mulai Sesi'));
    expect(panel.changes, hasLength(1)); // room belum dicek
    await tap(tester, find.text('Room 1 sudah siap dipakai'));
    await tap(tester, find.text('Mulai Sesi'));
    expect(panel.changes.last.$2, {'qr': 'SND-2712-084', 'mulai': true});
  });

  testWidgets('yang telat harus dipaksa, kode salah dijelaskan', (
    tester,
  ) async {
    final panel = FakePanel(PanelRole.owner, 14, 20);
    panel.replies[checkIn] = (
      200,
      {
        'masalah': {
          'sebab': 'telat',
          'pesan': 'Lewat batas telat.',
          'bisaDipaksa': true,
        },
        'booking': panel.bookings.first,
      },
    );
    await pumpPanel(tester, server: panel, path: '/check-in/SND-2712-084');
    expect(find.textContaining('14:15'), findsWidgets);
    await tap(tester, find.textContaining('Mulai'));
    expect(panel.changes.last.$2, {
      'qr': 'SND-2712-084',
      'mulai': true,
      'paksa': true,
    });

    panel.replies[checkIn] = (404, const {'error': 'Booking nggak ketemu.'});
    await pumpPanel(tester, server: panel, path: '/check-in/SALAH');
    expect(find.text('Kode nggak ketemu'), findsOneWidget);
  });

  testWidgets('jam bisa diblokir dan dibuka lagi', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/jadwal',
    );
    await tap(tester, find.bySemanticsLabel('Blokir Room 1 jam 16:00'));
    await tap(tester, find.text('Blokir'));
    expect(panel.changes.single.$1, 'POST /panel/studio/akustika/blokir');
    final body = panel.changes.single.$2! as Json;
    expect([body['roomId'], body['dari'], body['sampai']], ['room-1', 16, 18]);

    await tap(tester, find.textContaining('Servis AC'));
    await tap(tester, find.text('Buka'));
    expect(panel.changes.last.$2, {
      'roomId': 'room-2',
      'tanggal': '2026-12-27',
      'dari': 10,
      'sampai': 12,
    });
  });

  testWidgets('blokir di atas booking ditolak', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/jadwal',
    );
    // 17:00–19:00 menabrak booking jam 18:00.
    await tap(tester, find.bySemanticsLabel('Blokir Room 1 jam 17:00'));
    expect(find.textContaining('Ada booking'), findsOneWidget);
    await tap(tester, find.text('Blokir'));
    expect(panel.changes, isEmpty);
  });

  testWidgets('studio membatalkan booking', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/booking/SND-2712-084',
    );
    await tap(tester, find.text('Studio Tidak Bisa'));
    await tap(tester, find.text('Batalkan Booking'));
    expect(
      panel.changes.single.$1,
      'POST /panel/studio/akustika/bookings/SND-2712-084/batal',
    );
  });

  testWidgets('booking studio lain nggak bisa dibuka', (tester) async {
    await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/booking/SND-2712-079',
    );
    expect(find.text('Booking nggak ketemu'), findsWidgets);
  });

  testWidgets('operator nggak melihat pendapatan', (tester) async {
    await pumpPanel(tester, role: PanelRole.operator);
    expect(find.text('Sewa hari ini'), findsNothing);
    await pumpPanel(tester, role: PanelRole.operator, path: '/booking');
    expect(find.text('Akses terbatas'), findsOneWidget);
  });

  fits(
    PanelRole.owner,
    [
      '/',
      '/jadwal',
      '/booking',
      '/booking/SND-2712-060',
      '/booking/SND-2612-038',
      '/check-in',
      '/room',
      '/room/room-1',
      '/room/baru',
      '/alat',
      '/ulasan',
      '/pendapatan',
      '/staf',
      '/pengaturan',
    ],
    // Studio lain yang masih kosong.
    (tester, panel) async {
      panel.state.openStudio('loft');
      await settle(tester);
    },
  );

  testWidgets('tabel mingguan muat di layar sempit', (tester) async {
    await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/jadwal',
      size: const Size(700, 900),
    );
    await tap(tester, find.text('Minggu'));
    expect(find.text('6/12 jam'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
