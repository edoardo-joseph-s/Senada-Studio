import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/admin/data/panel_accounts.dart';
import 'package:senada_studio/admin/data/panel_partners.dart';

import 'admin_helpers.dart';

void main() {
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  PanelAccount account(String email) =>
      panelAccounts.firstWhere((a) => a.email == email);
  AdminState tono() => AdminState()..signIn(account('tono@email.example'));

  Finder field(String hint) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.hintText == hint,
  );

  testWidgets('undangan dari tim sampai pengajuan terkirim', (tester) async {
    final admin = AdminState()..signIn(account('ayu@senada.example'));
    expect(admin.canInviteOwner('tika@senada.example'), isFalse);
    admin
      ..inviteStudio('Nada Baru', 'Mira@email.example')
      ..signOut();
    expect(admin.waitingApplications, 2);
    await pumpPanel(tester, state: admin);
    await tester.enterText(field('nama@email.example'), 'mira@email.example');
    await tap(tester, find.text('Punya undangan?'));
    await tester.enterText(field('Nama sesuai KTP'), 'Mira Santoso');
    await tester.enterText(find.byType(TextField).last, 'pendek');
    await tester.pump();
    await tap(tester, find.text('Mulai Isi Data'));
    expect(find.text('Bikin akun pengelola'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'NadaBaru2026');
    await tester.pump();
    await tap(tester, find.text('Mulai Isi Data'));
    await tester.enterText(find.byType(TextField), temporaryCode);
    await tester.pump();
    await tap(tester, find.text('Aktifkan dan Masuk'));

    // Langkah 1: nama dari undangan, sisanya wajib diisi.
    expect(admin.registration!.name, 'Nada Baru');
    await tap(tester, find.text('Lanjut'));
    expect(find.text('Wajib diisi.'), findsNWidgets(4));
    await tester.enterText(
      field('Ceritakan singkat ruangan dan alatnya'),
      'Studio latihan',
    );
    await tester.enterText(field('Alamat lengkap'), 'Jl. Margonda 1, Depok');
    await tester.enterText(field('08xx'), '0812-xxxx-xxxx');
    await tester.enterText(field('Contoh: 10:00–22:00'), '08:00-22:00');
    await tap(tester, find.text('Rehearsal'));
    await tap(tester, find.text('Lanjut'));
    expect(find.textContaining('Tulis seperti'), findsOneWidget);
    await tester.enterText(field('Contoh: 10:00–22:00'), '12:00-21:00');
    await tap(tester, find.text('Lanjut'));

    // Langkah 2: minimal 1 room dan 6 foto.
    for (var i = 0; i < 5; i++) {
      await tap(tester, find.text('Tambah foto'));
    }
    await tap(tester, find.text('Lanjut'));
    expect(find.text('Kurang 1 foto lagi.'), findsOneWidget);
    await tap(tester, find.text('Tambah foto'));
    await tap(tester, find.text('Tambah Room'));
    await tester.enterText(field('Berapa orang'), '4');
    await tester.enterText(field('Contoh: 150000'), '100000');
    await tap(tester, find.text('Simpan'));
    await tap(tester, find.text('Lanjut'));

    // Langkah 3.
    await tap(tester, find.text('Pilih Foto'));
    await tap(tester, find.text('Pilih bank'));
    await tap(tester, find.text('BCA').last);
    await tester.enterText(field('Ketik nomor rekening'), '1234567890');
    await tester.enterText(
      field('Sama persis dengan di rekening'),
      'Mira Santoso',
    );
    await tap(tester, find.text('Kirim Pengajuan'));
    expect(admin.registration!.status, ApplicationStatus.draft);
    await tap(tester, find.textContaining('aku setuju'));
    await tap(tester, find.text('Kirim Pengajuan'));
    expect(find.text('Pengajuanmu lagi ditinjau'), findsOneWidget);
    expect(admin.registration!.area, 'Depok');
    expect(admin.waitingApplications, 3);

    // Datanya lengkap, jadi langsung tampil setelah disetujui.
    admin.approve(admin.registration!);
    await tester.pumpAndSettle();
    expect(find.text('Studiomu disetujui'), findsOneWidget);
    final studio = admin.studios.last;
    expect(studio.published, isTrue);
    expect(studio.account.label, 'BCA •••• 7890');
    expect(studio.hoursLabel('Jumat'), '12:00–21:00');
    await tap(tester, find.text('Buka Panel Studio'));
    expect(admin.studio, studio);
    expect(find.text('Ringkasan'), findsWidgets);
    expect(admin.ownStudios, [studio]);
  });

  testWidgets('perbaikan dibuka di langkahnya lalu dikirim ulang', (
    tester,
  ) async {
    final admin = tono();
    final a = admin.registration!
      ..status = ApplicationStatus.needsFix
      ..reviewedAt = DateTime(2026, 12, 27, 13, 45)
      ..fixes = ['Tambah 2 foto room']
      ..message = 'Fotonya kurang 2 lagi ya.';
    await pumpPanel(tester, state: admin);
    await tap(tester, find.text('Kirim Ulang'));
    expect(find.text('Kurang 2 foto lagi.'), findsOneWidget);
    await tap(tester, find.text('Tambah foto'));
    await tap(tester, find.text('Tambah foto'));
    await tap(tester, find.text('Simpan, Lanjut Nanti'));
    await tap(tester, find.text('Kirim Ulang'));
    expect(a.status, ApplicationStatus.review);
    expect(a.checked, isEmpty);
  });

  testWidgets('selama ditinjau datanya nggak bisa diubah', (tester) async {
    final admin = tono();
    await pumpPanel(tester, state: admin, path: '/pendapatan');
    await tap(tester, find.text('Lihat Data'));
    await tester.tap(find.text('Rehearsal'), warnIfMissed: false);
    await tester.pump();
    expect(admin.registration!.categories, contains('Rehearsal'));
    await tap(tester, find.text('Lanjut'));
    await tap(tester, find.text('Lanjut'));
    expect(find.text('Kirim Pengajuan'), findsNothing);
  });

  testWidgets('pemilik bisa mendaftarkan studio lain', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/daftar',
    );
    await tap(tester, find.text('Mulai Isi Data'));
    await tester.enterText(field('Nama studionya'), 'akustika space');
    await tester.pump();
    expect(find.text('Nama ini sudah dipakai studio lain.'), findsOneWidget);
    await tap(tester, find.text('Ke Panel'));
    expect(admin.studio.name, 'Akustika Space');
    expect(find.text('Ringkasan'), findsWidgets);
  });

  for (final status in ApplicationStatus.values) {
    testWidgets('pendaftaran ${status.name} muat di layar lebar dan sempit', (
      tester,
    ) async {
      for (final size in const [Size(1440, 1000), Size(390, 844)]) {
        final admin = tono();
        admin.registration!
          ..status = status
          ..fixes = StudioApplication.fixSteps.keys.toList()
          ..message = 'Alamat tidak bisa diverifikasi.';
        await pumpPanel(tester, state: admin, size: size);
        expect(tester.takeException(), isNull, reason: '$status $size');
        final open = find.text(
          status == ApplicationStatus.review ? 'Lihat Data' : 'Ajukan Lagi',
        );
        if (open.evaluate().isNotEmpty) await tap(tester, open);
        for (var step = 0; step < 2; step++) {
          if (find.text('Lanjut').evaluate().isEmpty) break;
          await tap(tester, find.text('Lanjut'));
          expect(tester.takeException(), isNull, reason: 'langkah $step $size');
        }
      }
    });
  }
}
