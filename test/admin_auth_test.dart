import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';

import 'fake_panel.dart';

void main() {
  Future<void> fillSignIn(WidgetTester tester, String password) async {
    await tester.enterText(find.byType(TextField).first, 'ayu@senada.example');
    await tester.enterText(find.byType(TextField).last, password);
    await tester.pump();
    await tap(tester, find.text('Masuk'));
  }

  testWidgets('masuk lalu panelnya mengikuti peran dari server', (
    tester,
  ) async {
    final panel = FakePanel()..role = PanelRole.admin;
    await pumpPanel(tester, server: panel);
    await fillSignIn(tester, 'salah');
    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
    expect(panel.state.account, isNull);

    await fillSignIn(tester, 'benar');
    expect(panel.state.account?.role, PanelRole.admin);
    expect(find.text('Ringkasan'), findsWidgets);

    // Perannya diganti admin lain saat panelnya terbuka.
    panel.role = PanelRole.partner;
    panel.state.touch({'staf'});
    await settle(tester);
    expect(panel.state.account?.role, PanelRole.partner);
    await tap(tester, find.text('Refund'));
    expect(find.text('Peranmu nggak bisa membuka halaman ini'), findsOneWidget);
  });

  testWidgets('akun penyewa ditolak', (tester) async {
    final panel = await pumpPanel(tester);
    await fillSignIn(tester, 'benar');
    expect(find.text('Akun ini nggak punya akses ke panel'), findsOneWidget);
    expect(panel.state.account, isNull);
    await tap(tester, find.text('Pakai Akun Lain'));
    expect(find.text('Selamat Datang Pengelola'), findsOneWidget);
  });

  testWidgets('lupa kata sandi mengirim tautan', (tester) async {
    final panel = await pumpPanel(tester);
    await tap(tester, find.text('Lupa kata sandi?'));
    await tester.enterText(find.byType(TextField), 'ayu@senada.example');
    await tester.pump();
    await tap(tester, find.text('Kirim Tautan'));
    expect(panel.login.sentTo, ['ayu@senada.example']);
    expect(find.text('Cek email kamu'), findsOneWidget);
  });

  testWidgets('yang diundang minta tautan kata sandi', (tester) async {
    final panel = await pumpPanel(tester);
    await tap(tester, find.text('Punya undangan?'));
    await tester.enterText(find.byType(TextField), 'ayu@senada.example');
    await tester.pump();
    await tap(tester, find.text('Kirim Tautan'));
    expect(panel.login.sentTo, ['ayu@senada.example']);
    expect(find.text('Cek email kamu'), findsOneWidget);
  });

  testWidgets('perangkat diingat kecuali centangnya dilepas', (tester) async {
    final panel = await pumpPanel(tester, server: FakePanel());
    await fillSignIn(tester, 'benar');
    expect(panel.login.remembered, isTrue);
    await tap(tester, find.text('Pakai Akun Lain'));
    await tap(tester, find.text('Ingat perangkat ini 30 hari'));
    await fillSignIn(tester, 'benar');
    expect(panel.login.remembered, isFalse);
  });

  testWidgets('keluar lewat menu profil', (tester) async {
    final panel = await pumpPanel(tester, role: PanelRole.owner);
    await tap(tester, find.text('AL'));
    await tap(tester, find.text('Keluar'));
    await tap(tester, find.text('Ya, Keluar'));
    expect(tester.takeException(), isNull);
    expect(panel.login.email, isNull);
    expect(find.text('Selamat Datang Pengelola'), findsOneWidget);
  });

  testWidgets('server putus bisa dicoba lagi', (tester) async {
    final panel = FakePanel(PanelRole.admin)..offline = true;
    await pumpPanel(tester, server: panel);
    expect(find.textContaining('koneksi'), findsOneWidget);
    panel.offline = false;
    await tap(tester, find.text('Coba Lagi'));
    expect(find.text('Ringkasan'), findsWidgets);
  });

  test('hak akses sesuai tabel peran', () {
    PanelAccess access(PanelRole role, PanelArea area) => role.access(area);
    expect(access(PanelRole.admin, PanelArea.rules), PanelAccess.edit);
    expect(access(PanelRole.finance, PanelArea.money), PanelAccess.edit);
    expect(access(PanelRole.finance, PanelArea.booking), PanelAccess.view);
    expect(access(PanelRole.finance, PanelArea.users), PanelAccess.none);
    expect(access(PanelRole.partner, PanelArea.money), PanelAccess.none);
    expect(access(PanelRole.operator, PanelArea.income), PanelAccess.none);
  });

  testWidgets('login muat di layar sempit dan teks besar', (tester) async {
    await pumpPanel(tester, size: const Size(360, 700), textScale: 1.3);
    expect(tester.takeException(), isNull);
  });
}
