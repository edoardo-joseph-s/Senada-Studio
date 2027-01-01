import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/admin/data/panel_accounts.dart';
import 'package:senada_studio/admin/studio/check_in_page.dart';
import 'package:senada_studio/models/order.dart';

import 'admin_helpers.dart';

void main() {
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  AdminState at(int hour, int minute) =>
      AdminState(clock: () => DateTime(2026, 12, 27, hour, minute))
        ..signIn(panelAccounts.firstWhere((a) => a.role == PanelRole.owner));

  test('angka Akustika sama dengan pencairannya', () {
    final admin = at(13, 40);
    expect(admin.studioSessions(admin.now()), hasLength(10));
    final week = [
      for (var day = 21; day <= 27; day++)
        ...admin.studioSessions(DateTime(2026, 12, day)),
    ];
    final payout = admin.payouts.first;
    expect(week, hasLength(payout.sessions));
    expect(week.fold(0, (sum, b) => sum + b.pricing.rent), payout.gross);
  });

  test('e-ticket diperiksa sesuai status dan jamnya', () {
    String? title(AdminState admin, String code) =>
        checkTicket(admin, code).title;
    final admin = at(13, 40);
    expect(title(admin, ' snd-2712-084 '), isNull);
    expect(title(admin, 'SND-2712-999'), 'Kode nggak ketemu');
    // Booking studio lain nggak boleh kelihatan datanya.
    expect(title(admin, 'SND-2712-079'), 'Kode nggak ketemu');
    expect(checkTicket(admin, 'SND-2712-079').booking, isNull);
    expect(title(admin, 'SND-3112-130'), 'Bukan jadwal hari ini');
    expect(title(admin, 'SND-2712-060'), 'E-ticket sudah dipakai');
    expect(title(admin, 'SND-2612-030'), 'Booking dibatalkan');
    expect(title(admin, 'SND-2612-038'), 'Ditandai tidak datang');
    expect(title(admin, 'SND-2712-066'), 'Belum waktunya check-in');
    expect(title(at(14, 15), 'SND-2712-084'), isNull);
    expect(checkTicket(at(14, 16), 'SND-2712-084').late, isTrue);
  });

  testWidgets('resepsionis memulai sesi dari kode', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.reception,
      path: '/check-in',
    );
    await tester.enterText(find.byType(EditableText).last, 'SND-2712-084');
    await tap(tester, find.text('Cek'));
    await tap(tester, find.text('Mulai Sesi'));
    expect(admin.booking('SND-2712-084')!.isPlaying, isFalse);
    await tap(tester, find.text('Room 1 sudah siap dipakai'));
    await tap(tester, find.text('Mulai Sesi'));
    expect(admin.booking('SND-2712-084')!.isPlaying, isTrue);
  });

  testWidgets('jam yang diblokir nggak bisa dipesan', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/jadwal',
    );
    final booking = admin.booking('SND-2712-084')!;
    final four = DateTime(2026, 12, 27, 16);
    expect(admin.isFree(booking.studio, 'Room 1', four), isTrue);
    await tap(tester, find.bySemanticsLabel('Blokir Room 1 jam 16:00'));
    await tap(tester, find.text('Blokir'));
    expect(admin.isFree(booking.studio, 'Room 1', four), isFalse);

    await tap(tester, find.textContaining('Servis AC'));
    await tap(tester, find.text('Buka'));
    expect(admin.blocks.single.room, 'Room 1');
  });

  testWidgets('blokir di atas booking ditolak', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/jadwal',
    );
    // 17:00–19:00 menabrak booking jam 18:00.
    await tap(tester, find.bySemanticsLabel('Blokir Room 1 jam 17:00'));
    expect(find.textContaining('Ada booking'), findsOneWidget);
    await tap(tester, find.text('Blokir'));
    expect(admin.blocks, hasLength(1));
  });

  testWidgets('studio batal berarti refund penuh', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/booking/SND-2712-084',
    );
    await tap(tester, find.text('Studio Tidak Bisa'));
    await tap(tester, find.text('Batalkan Booking'));
    final booking = admin.booking('SND-2712-084')!;
    expect(booking.status, OrderStatus.cancelled);
    expect(admin.refundOf(booking)!.amount, booking.pricing.total);
    // Tindakan studio bukan bagian log tim Senada.
    expect(admin.log.first.by, 'Tika Rahma');
  });

  testWidgets('booking studio lain nggak bisa dibuka', (tester) async {
    await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/booking/SND-2712-079',
    );
    expect(find.text('Booking nggak ketemu'), findsWidgets);
    expect(find.text('Dimas Aditya'), findsNothing);
  });

  testWidgets('operator nggak melihat pendapatan', (tester) async {
    await pumpPanel(tester, role: PanelRole.operator);
    expect(find.text('Sewa hari ini'), findsNothing);
    await pumpPanel(tester, role: PanelRole.operator, path: '/booking');
    expect(find.text('Akses terbatas'), findsOneWidget);
  });

  for (final path in [
    '/',
    '/jadwal',
    '/booking',
    '/booking/SND-2712-052',
    '/booking/SND-2612-038',
    '/check-in',
    '/check-in/SND-2712-084',
    '/check-in/SND-3112-130',
    '/room',
    '/room/Room 1',
    '/room/baru',
    '/alat',
    '/ulasan',
    '/pendapatan',
    '/staf',
    '/pengaturan',
  ]) {
    testWidgets('studio $path muat di layar lebar dan sempit', (tester) async {
      for (final size in const [Size(1440, 1000), Size(700, 900)]) {
        final admin = await pumpPanel(
          tester,
          role: PanelRole.owner,
          path: path == '/' ? null : path,
          size: size,
        );
        expect(tester.takeException(), isNull, reason: '$path $size');
        // Studio baru yang masih kosong.
        admin.openStudio('Akustika Loft');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$path kosong $size');
      }
    });
  }

  testWidgets('studio baru diminta melengkapi profilnya', (tester) async {
    final admin = await pumpPanel(tester, role: PanelRole.owner);
    admin.openStudio('Akustika Loft');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Studio & Room'));
    expect(find.text('Studio belum tampil di aplikasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tabel mingguan muat di layar sempit', (tester) async {
    await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/jadwal',
      size: const Size(700, 900),
    );
    await tap(tester, find.text('Minggu'));
    expect(find.text('4/6'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
