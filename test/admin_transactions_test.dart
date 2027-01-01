import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/admin/csv.dart';
import 'package:senada_studio/admin/data/panel_accounts.dart';
import 'package:senada_studio/admin/data/panel_bookings.dart';
import 'package:senada_studio/models/order.dart';

import 'admin_helpers.dart';

void main() {
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('batal booking berbayar mengembalikan biaya kalau salah studio', (
    tester,
  ) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/booking/SND-2712-084',
    );
    await tap(tester, find.text('Batalkan dan Refund'));
    expect(find.text('Rp333.000'), findsOneWidget);
    await tap(tester, find.text('Studio tutup atau alat rusak'));
    await tap(tester, find.text('Batalkan Booking'));
    final booking = admin.booking('SND-2712-084')!;
    expect(booking.status, OrderStatus.cancelled);
    expect(admin.refundOf(booking)!.amount, 340000);
    expect(admin.refundOf(booking)!.status, RefundStatus.needsAccount);
  });

  test('jadwal bentrok ditolak, yang bersebelahan boleh', () {
    final admin = AdminState();
    final booking = admin.booking('SND-2712-084')!;
    bool free(int hour) => admin.isFree(
      booking.studio,
      'Room 1',
      DateTime(2026, 12, 27, hour),
      except: booking,
    );
    expect(free(17), isFalse); // 18:00 sudah dipesan
    expect(free(16), isTrue);
    expect(free(14), isTrue);
  });

  testWidgets('refund cuma jalan kalau nama rekening cocok', (tester) async {
    final admin = AdminState();
    admin.refunds.first.account = const RefundAccount(
      bank: 'BCA',
      number: '1234567890',
      owner: 'Orang Lain',
    );
    await pumpPanel(
      tester,
      role: PanelRole.finance,
      path: '/refund',
      state: admin,
    );
    await tester.tap(find.text('Proses Refund'));
    await tester.pumpAndSettle();
    expect(find.text('Kirim Refund'), findsNothing);

    await tap(tester, find.text('SND-2912-022'));
    await tap(tester, find.text('Proses Refund'));
    await tap(tester, find.text('Kirim Refund'));
    expect(admin.refunds[1].status, RefundStatus.sent);
    expect(admin.refunds[1].sentBy, 'Reza Maulana');
  });

  testWidgets('pencairan butuh kode dan melewati rekening bermasalah', (
    tester,
  ) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.finance,
      path: '/pencairan',
    );
    await tap(tester, find.text('Setujui Pencairan'));
    expect(find.text('Setujui pencairan Rp24.552.000?'), findsOneWidget);
    final field = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, '000000');
    await tester.pump();
    await tap(tester, find.text('Setujui'));
    expect(admin.payouts.any((p) => p.approved), isFalse);
    await tester.enterText(field, temporaryCode);
    await tester.pump();
    await tap(tester, find.text('Setujui'));
    expect(admin.payouts.where((p) => p.approved), hasLength(4));
    expect(admin.payouts.last.approved, isFalse);
  });

  testWidgets('pembayaran telat bisa diaktifkan lagi', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/pembayaran/SND-2712-088',
    );
    await tap(tester, find.text('Simpan Keputusan'));
    expect(admin.booking('SND-2712-088')!.status, OrderStatus.active);
  });

  testWidgets('peran yang cuma melihat nggak bisa mengubah', (tester) async {
    await pumpPanel(
      tester,
      role: PanelRole.finance,
      path: '/booking/SND-2712-084',
    );
    expect(find.textContaining('cuma bisa melihat'), findsOneWidget);
    await tester.tap(find.text('Batalkan dan Refund'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('peran tanpa akses dihentikan di alamat langsung', (
    tester,
  ) async {
    await pumpPanel(tester, role: PanelRole.partner, path: '/refund');
    expect(find.text('Peranmu nggak bisa membuka halaman ini'), findsOneWidget);
  });

  test('CSV aman dari kutip dan rumus', () {
    expect(
      csvOf([
        ['=1+1', 'a "b"', -5],
      ]),
      '"\'=1+1","a ""b""","-5"',
    );
  });

  for (final path in [
    '/',
    '/booking',
    '/booking/SND-2712-091',
    '/booking/tidak-ada',
    '/pembayaran',
    '/refund',
    '/pencairan',
    '/cari?q=Raka',
  ]) {
    testWidgets('$path muat di layar lebar dan sempit', (tester) async {
      for (final size in const [Size(1440, 1000), Size(700, 900)]) {
        await pumpPanel(
          tester,
          role: PanelRole.admin,
          path: path == '/' ? null : path,
          size: size,
        );
        expect(tester.takeException(), isNull, reason: '$path $size');
      }
    });
  }
}
