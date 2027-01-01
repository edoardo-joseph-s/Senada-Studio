import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/admin/data/panel_accounts.dart';
import 'package:senada_studio/admin/data/panel_support.dart';

import 'admin_helpers.dart';

void main() {
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('balasan siap dikirim dan pesan pindah ke Diproses', (
    tester,
  ) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.support,
      path: '/bantuan',
    );
    await tap(tester, find.text('Pakai Balasan Siap'));
    await tap(tester, find.text('Pakai'));
    await tap(tester, find.text('Kirim Balasan'));
    expect(admin.tickets.first.replies.single, startsWith('Halo Yoga, '));
    expect(admin.tickets.first.status, TicketStatus.progress);
    expect(admin.openTickets, 3);
  });

  testWidgets('aturan baru divalidasi dan nggak mengubah pencairan lama', (
    tester,
  ) async {
    final admin = await pumpPanel(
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
    expect(admin.rules.numbers[PanelRules.commission], 12);
    expect(admin.commissionPercent, 10);
  });

  testWidgets('akses yang dicabut nggak bisa masuk lagi', (tester) async {
    final admin = await pumpPanel(tester, role: PanelRole.admin, path: '/tim');
    await tap(tester, find.text('Reza Maulana'));
    await tap(tester, find.text('Cabut akses'));
    await tap(tester, find.text('Cabut Akses'));
    expect(
      admin.checkPassword('reza@senada.example', temporaryPassword),
      SignInResult.wrong,
    );
    expect(admin.log.first.text, 'Mencabut akses Reza Maulana');
  });

  testWidgets('peran sendiri nggak bisa diubah', (tester) async {
    await pumpPanel(tester, role: PanelRole.admin, path: '/tim');
    await tap(tester, find.text('Ayu Lestari'));
    expect(find.textContaining('Ini akunmu sendiri'), findsOneWidget);
    expect(find.text('Cabut akses'), findsNothing);
  });

  test('undangan yang dibatalkan nggak berlaku lagi', () {
    final admin = AdminState()..signIn(panelAccounts.first);
    admin.invite(' Baru@Senada.example ', PanelRole.finance);
    expect(
      admin.inviteFor('baru@senada.example')!.account.role,
      PanelRole.finance,
    );
    // Belum menerima undangan berarti belum bisa masuk.
    expect(
      admin.checkPassword('baru@senada.example', temporaryPassword),
      SignInResult.wrong,
    );
    admin.removeMember(admin.members.last);
    expect(admin.inviteFor('baru@senada.example'), isNull);
  });

  for (final path in ['/bantuan', '/aturan', '/tim', '/log', '/akun']) {
    testWidgets('$path muat di layar lebar dan sempit', (tester) async {
      for (final size in const [Size(1440, 1000), Size(700, 900)]) {
        await pumpPanel(tester, role: PanelRole.admin, path: path, size: size);
        expect(tester.takeException(), isNull, reason: '$path $size');
      }
    });
  }
}
