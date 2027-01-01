import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/admin/data/panel_accounts.dart';

import 'admin_helpers.dart';

void main() {
  Future<void> fillSignIn(
    WidgetTester tester,
    String email,
    String password,
  ) async {
    await tester.enterText(find.byType(TextField).first, email);
    await tester.enterText(find.byType(TextField).last, password);
    await tester.pump();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
  }

  testWidgets('masuk butuh kata sandi lalu kode yang benar', (tester) async {
    final admin = await pumpPanel(tester);
    await fillSignIn(tester, 'ayu@senada.example', 'salah');
    expect(find.textContaining('Sisa 4 percobaan'), findsOneWidget);

    await fillSignIn(tester, 'ayu@senada.example', temporaryPassword);
    expect(find.text('Masukkan kode'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '000000');
    await tester.pump();
    await tester.tap(find.text('Verifikasi'));
    await tester.pump();
    expect(find.textContaining('Kode salah'), findsOneWidget);
    expect(admin.account, isNull);

    // Enter langsung setelah mengetik, sebelum layarnya diperbarui.
    await tester.enterText(find.byType(TextField), temporaryCode);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(admin.account?.role, PanelRole.admin);
    expect(find.text('Ringkasan'), findsWidgets);
  });

  testWidgets('akun penyewa ditolak', (tester) async {
    final admin = await pumpPanel(tester);
    await fillSignIn(tester, 'raka@email.example', temporaryPassword);
    expect(find.text('Akun ini nggak punya akses ke panel'), findsOneWidget);
    expect(admin.account, isNull);
  });

  testWidgets('undangan: kata sandi dicek, lalu masuk dengan perannya', (
    tester,
  ) async {
    final admin = await pumpPanel(tester);
    await tester.tap(find.text('Punya undangan?'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(1), 'pendek');
    await tester.enterText(fields.at(2), 'pendek');
    await tester.tap(find.text('Terima Undangan'));
    await tester.pumpAndSettle();
    expect(find.text('Gabung ke Tim Senada'), findsOneWidget);

    await tester.enterText(fields.at(1), 'panjang12345');
    await tester.enterText(fields.at(2), 'panjang12345');
    await tester.tap(find.text('Terima Undangan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), temporaryCode);
    await tester.pump();
    await tester.tap(find.text('Aktifkan dan Masuk'));
    await tester.pumpAndSettle();
    expect(admin.account?.role, PanelRole.support);
  });

  test('terkunci setelah 5 kali salah sampai kata sandi diganti', () {
    final admin = AdminState();
    const email = 'ayu@senada.example';
    for (var i = 0; i < 5; i++) {
      admin.checkPassword(email, 'salah');
    }
    expect(admin.checkPassword(email, temporaryPassword), SignInResult.locked);
    admin.setPassword(email, 'KataSandi2027');
    expect(admin.checkPassword(email, temporaryPassword), SignInResult.wrong);
    expect(admin.checkPassword(email, 'KataSandi2027'), SignInResult.ok);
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
