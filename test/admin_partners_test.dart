import 'package:flutter_test/flutter_test.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/admin/data/panel_partners.dart';

import 'fake_panel.dart';

void main() {
  testWidgets('studio baru disetujui setelah semua pemeriksaan dicentang', (
    tester,
  ) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.partner,
      path: '/studio?tab=pengajuan',
    );
    await tap(tester, find.text('Setujui Studio'));
    expect(panel.changes, isEmpty);

    await tap(tester, find.text(StudioApplication.photoCheck));
    expect(panel.changes.single.$2, {
      'aksi': 'cek',
      'dicek': [StudioApplication.photoCheck],
    });
    panel.applications.single['dicek'] = StudioApplication.checks;
    panel.state.touch({'pendaftaran'});
    await settle(tester);
    await tap(tester, find.text('Setujui Studio'));
    expect(panel.changes.last.$2, {'aksi': 'setujui'});
  });

  testWidgets('undang studio membuat akun dan mengirim tautannya', (
    tester,
  ) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.partner,
      path: '/studio',
    );
    await tap(tester, find.text('Undang Studio'));
    await tester.enterText(field('Nama studionya'), 'Nada Baru');
    await tester.enterText(field('nama@email.example'), 'mira@email.example');
    await tester.pump();
    await tap(tester, find.text('Kirim Undangan'));
    expect(panel.changes.single.$1, 'POST /panel/tim/undang-studio');
    expect(panel.login.sentTo, ['mira@email.example']);
  });

  testWidgets('rekening yang disetujui sama dengan yang dilihat', (
    tester,
  ) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.finance,
      path: '/studio/melodi',
    );
    await tap(tester, find.text('Setujui Rekening'));
    expect(panel.changes.single.$2, {'cocok': true, 'nomor': '9988776655'});
  });

  testWidgets('blokir dan buka blokir pengguna', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.support,
      path: '/pengguna/raka@email.example',
    );
    await tap(tester, find.text('Blokir Pengguna'));
    await tap(tester, find.text('Blokir'));
    expect(panel.changes.single.$1, 'POST /panel/tim/pengguna/raka/blokir');
    expect(panel.changes.single.$2, {
      'blokir': true,
      'alasan': 'Promosi atau spam',
    });
    await pumpPanel(
      tester,
      server: panel,
      path: '/pengguna/lukman@email.example',
    );
    await tap(tester, find.text('Buka Blokir').first);
    await tap(tester, inDialog(find.text('Buka Blokir')));
    expect(panel.changes.last.$2, {'blokir': false});
  });

  testWidgets('ulasan disembunyikan dengan alasan', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/ulasan',
    );
    expect(find.text('Kedap suara banget.'), findsNothing);
    await tap(tester, find.text('Sembunyikan').first);
    await tap(tester, inDialog(find.text('Sembunyikan')));
    expect(
      panel.changes.single.$1,
      'POST /panel/tim/ulasan/SND-1012-001/tampil',
    );
    expect(panel.changes.single.$2, {
      'tampil': false,
      'alasan': 'Promosi atau spam',
    });
  });

  fits(PanelRole.admin, [
    '/studio',
    '/studio?tab=pengajuan',
    '/studio/akustika',
    '/studio/melodi',
    '/studio/nada-kita',
    '/studio/tidak-ada',
    '/pengguna',
    '/pengguna/raka@email.example',
    '/pengguna/lukman@email.example',
    '/ulasan',
  ]);
}
