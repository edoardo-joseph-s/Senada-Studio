import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/admin/data/panel_accounts.dart';
import 'package:senada_studio/admin/data/panel_bookings.dart';
import 'package:senada_studio/admin/data/panel_gear.dart';
import 'package:senada_studio/admin/data/panel_partners.dart';

import 'admin_helpers.dart';

void main() {
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  AdminState signedIn(PanelRole role) =>
      AdminState(clock: () => DateTime(2026, 12, 27, 13, 40))
        ..signIn(panelAccounts.firstWhere((a) => a.role == role));

  test('pendapatan bulan ini sama dengan jumlah minggunya', () {
    final admin = signedIn(PanelRole.owner);
    final weeks = admin.incomeWeeks;
    expect(weeks.map((w) => w.gross), [11400000, 10200000, 9300000, 7200000]);
    expect(weeks.first.label, '21–27 Des 2026');
    expect(weeks.last.label, '30 Nov–6 Des 2026');
    expect(weeks.first.gross, admin.payouts.first.gross);
  });

  test('ganti rekening menahan pencairan sampai disetujui', () {
    final admin = signedIn(PanelRole.owner);
    final studio = admin.studio;
    final payout = admin.payouts.firstWhere((p) => p.studio == studio.name);
    final old = studio.account.label;
    admin.submitAccount('BCA •••• 4321', 'Bagas Wirawan');
    expect(studio.account.status, AccountStatus.checking);
    expect(studio.account.previous, old);
    expect(payout.held, isTrue);
    admin.approveAccount(studio);
    expect(payout.held, isFalse);
  });

  test('jam buka dan room yang ditutup nggak bisa dipesan', () {
    final admin = signedIn(PanelRole.owner);
    final info = admin.studio.info;
    final evening = DateTime(2026, 12, 29, 20);
    expect(admin.isFree(info, 'Room 1', evening), isTrue);
    admin.studio.hours['Senin–Kamis'] = (10, 21);
    expect(admin.isFree(info, 'Room 1', evening), isFalse);
    expect(admin.isFree(info, 'Room 1', DateTime(2026, 12, 29, 19)), isTrue);
    admin.studio.hours['Senin–Kamis'] = null;
    expect(admin.isFree(info, 'Room 1', DateTime(2026, 12, 29, 12)), isFalse);
    final saturday = DateTime(2027, 1, 2, 12);
    expect(admin.isFree(info, 'Room 1', saturday), isTrue);
    admin.studio.rooms.first.open = false;
    expect(admin.isFree(info, 'Room 1', saturday), isFalse);
  });

  test('studio tampil setelah lengkap', () {
    final admin = signedIn(PanelRole.owner)..openStudio('Akustika Loft');
    final loft = admin.studio;
    void fill() {
      loft.about = 'Studio baru';
      loft.photos = samplePhotos.take(5).toList();
      loft.rooms.add(PanelRoom('Room 1', 'Deluxe', 150000));
    }

    admin.saveStudio(fill);
    expect(loft.published, isFalse);
    admin.saveStudio(() => loft.photos.add(samplePhotos.first));
    expect(loft.published, isTrue);
  });

  test('staf hanya melihat studio pemiliknya', () {
    for (final role in [PanelRole.reception, PanelRole.operator]) {
      final admin = signedIn(role);
      expect(admin.studio.name, 'Akustika Space');
      expect(admin.ownStudios.every((s) => s.manager == 'Bagas Wirawan'), true);
    }
  });

  testWidgets('room baru wajib lengkap', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/room/baru',
    );
    await tap(tester, find.text('Simpan'));
    expect(find.text('Wajib diisi.'), findsNWidgets(4));
    Finder field(String hint) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.hintText == hint,
    );
    await tester.enterText(field('Contoh: Room 4'), 'room 1');
    await tester.enterText(field('Berapa orang'), '5');
    await tester.enterText(field('Panjang × lebar'), '4 × 4 m');
    await tester.enterText(field('Contoh: 150000'), '100000');
    await tap(tester, find.text('Simpan'));
    expect(find.text('Sudah ada room dengan nama ini.'), findsOneWidget);
    await tester.enterText(field('Contoh: Room 4'), 'Room 4');
    await tap(tester, find.text('Simpan'));
    expect(admin.studio.rooms.last.name, 'Room 4');
    expect(admin.studio.rooms.last.price, 100000);
  });

  testWidgets('room dengan booking aktif nggak bisa dihapus', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/room/Room 1',
    );
    await tap(tester, find.text('Hapus Room'));
    expect(find.textContaining('booking aktif di room'), findsOneWidget);
    await tap(tester, find.text('Hapus Room').last);
    expect(admin.studio.rooms, hasLength(3));
  });

  testWidgets('alat rusak langsung disembunyikan', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.operator,
      path: '/alat',
    );
    await tap(tester, find.text('Drum Set'));
    await tap(tester, find.text('Nggak bisa dipakai'));
    await tap(tester, find.text('Simpan'));
    final drum = admin.studio.rooms.first.gear.first;
    expect(drum.condition, GearCondition.broken);
    expect(drum.shown, isFalse);
  });

  testWidgets('balas ulasan mengurangi yang belum dibalas', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/ulasan',
    );
    expect(admin.unanswered, hasLength(1));
    await tap(tester, find.text('Balas'));
    await tester.enterText(find.byType(TextField).last, 'Makasih masukannya.');
    await tester.pump();
    await tap(tester, find.text('Kirim Balasan'));
    expect(admin.unanswered, isEmpty);
    expect(find.text('Makasih masukannya.'), findsOneWidget);
  });

  testWidgets('rekening baru wajib nomor yang benar', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/pendapatan',
    );
    await tap(tester, find.text('Ganti Rekening'));
    await tap(tester, find.text('Kirim untuk Dicek'));
    expect(find.text('Wajib diisi.'), findsNWidgets(3));
    expect(admin.studio.account.status, AccountStatus.ok);
  });

  test('periode sesi dan tanggal kirimnya', () {
    final week = StudioWeek(DateTime(2026, 12, 21), const {'VIP': (1, 5)});
    expect(week.paidOn, DateTime(2026, 12, 28));
    expect(week.end, DateTime(2026, 12, 27));
  });
}
