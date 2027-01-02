import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';

import 'fake_panel.dart';

void main() {
  testWidgets('balasan siap dikirim ke percakapannya', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.support,
      path: '/bantuan',
    );
    await tap(tester, find.text('Pakai Balasan Siap'));
    await tap(tester, find.text('Pakai'));
    await tap(tester, find.text('Kirim Balasan'));
    final (path, body) = panel.changes.single;
    expect(path, 'POST /panel/tim/bantuan/tanya-1');
    expect((body! as Json)['pesan'], startsWith('Halo Yoga, '));
    expect((body as Json)['selesai'], isFalse);
  });

  testWidgets('aturan baru divalidasi dan dikonfirmasi', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/aturan',
    );
    final commission = find.byType(EditableText).at(4);
    await tester.enterText(commission, '150');
    await tester.pump();
    expect(find.text('Paling banyak 100%.'), findsOneWidget);
    await tap(tester, find.text('Simpan Perubahan'));
    expect(find.byType(Dialog), findsNothing);

    await tester.enterText(commission, '12');
    await tester.pump();
    expect(find.text('Rp264.000'), findsOneWidget);
    await tap(tester, find.text('Simpan Perubahan'));
    expect(find.text('10% → 12%'), findsOneWidget);
    await tap(tester, find.text('Simpan'));
    final saved = panel.changes.single.$2! as Json;
    expect(saved['komisi'], 12);
    expect(saved['batasBayarMenit'], 5);
  });

  testWidgets('undang, lalu cabut akses anggota', (tester) async {
    final panel = await pumpPanel(tester, role: PanelRole.admin, path: '/tim');
    await tap(tester, find.text('Undang Anggota'));
    await tester.enterText(field('nama@senada.example'), 'baru@senada.example');
    await tester.pump();
    await tap(tester, find.text('Kirim Undangan'));
    expect(panel.changes.single.$2, {
      'email': 'baru@senada.example',
      'peran': 'keuangan',
    });
    expect(panel.login.sentTo, ['baru@senada.example']);

    await tap(tester, find.text('reza@senada.example'));
    await tap(tester, find.text('Cabut akses'));
    await tap(tester, find.text('Cabut Akses'));
    expect(panel.changes.last.$1, 'DELETE /panel/tim/anggota/reza');
  });

  testWidgets('peran sendiri nggak bisa diubah', (tester) async {
    await pumpPanel(tester, role: PanelRole.admin, path: '/tim');
    await tap(tester, find.text('ayu@senada.example'));
    expect(find.textContaining('Ini akunmu sendiri'), findsOneWidget);
    expect(find.text('Cabut akses'), findsNothing);
  });

  fits(PanelRole.admin, ['/bantuan', '/aturan', '/tim', '/log', '/akun']);
}
