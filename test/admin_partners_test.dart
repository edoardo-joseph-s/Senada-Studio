import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/admin/data/panel_partners.dart';

import 'admin_helpers.dart';

void main() {
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('studio baru disetujui setelah semua pemeriksaan dicentang', (
    tester,
  ) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.partner,
      path: '/studio?tab=pengajuan',
    );
    await tap(tester, find.text('Setujui Studio'));
    expect(admin.studios, hasLength(8));

    await tap(tester, find.text(StudioApplication.photoCheck));
    await tap(tester, find.text(StudioApplication.accountCheck));
    await tap(tester, find.text('Setujui Studio'));
    expect(admin.studios.last.name, 'Harmoni Lab');
    expect(admin.studios.last.published, isFalse);
    expect(admin.waitingApplications, 1);
    expect(admin.log.first.by, 'Galih Saputro');
  });

  testWidgets('rekening disetujui melepas pencairan yang ditahan', (
    tester,
  ) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.finance,
      path: '/studio/melodi-hub',
    );
    expect(admin.payouts.last.held, isTrue);
    await tap(tester, find.text('Setujui Rekening'));
    expect(admin.payouts.last.held, isFalse);
  });

  testWidgets('blokir dan buka blokir pengguna', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.support,
      path: '/pengguna/raka@email.example',
    );
    await tap(tester, find.text('Blokir Pengguna'));
    await tap(tester, find.text('Blokir'));
    expect(admin.users.first.status, 'Diblokir');
    await tap(tester, find.text('Buka Blokir').first);
    await tap(
      tester,
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Buka Blokir'),
      ),
    );
    expect(admin.users.first.status, 'Aktif');
  });

  testWidgets('ulasan yang disembunyikan keluar dari laporan', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/ulasan',
    );
    await tap(tester, find.text('Sembunyikan').first);
    await tap(
      tester,
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Sembunyikan'),
      ),
    );
    expect(admin.reviews.first.hidden, isTrue);
    expect(admin.reportedReviews, 1);
  });

  for (final path in [
    '/studio',
    '/studio?tab=pengajuan',
    '/studio/akustika-space',
    '/studio/melodi-hub',
    '/studio/tidak-ada',
    '/pengguna',
    '/pengguna/raka@email.example',
    '/pengguna/lukman@email.example',
    '/ulasan',
  ]) {
    testWidgets('$path muat di layar lebar dan sempit', (tester) async {
      for (final size in const [Size(1440, 1000), Size(700, 900)]) {
        await pumpPanel(tester, role: PanelRole.admin, path: path, size: size);
        expect(tester.takeException(), isNull, reason: '$path $size');
      }
    });
  }
}
