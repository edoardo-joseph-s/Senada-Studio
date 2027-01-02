import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/main.dart';
import 'package:senada_studio/models/order.dart';
import 'package:senada_studio/pages/auth_pages.dart';
import 'package:senada_studio/pages/edit_profile_page.dart';
import 'package:senada_studio/pages/help_page.dart';
import 'package:senada_studio/pages/legal_page.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/my_reviews_page.dart';
import 'package:senada_studio/pages/settings_pages.dart';
import 'package:senada_studio/pages/support_page.dart';
import 'package:senada_studio/pages/viewed_page.dart';
import 'package:senada_studio/widgets/app_tab_bar.dart';

import 'fake_server.dart';
import 'helpers.dart';

void main() {
  late FakeServer server;
  setUp(() => server = FakeServer());

  testWidgets('S&K baru muncul sekali waktu aplikasi dibuka', (tester) async {
    server.termsVersion = '2';
    await tester.pumpWidget(SenadaApp(state: server.app));
    await settle(tester);
    await tapText(tester, 'Baca Dulu');
    expect(find.text('1. Booking dan pembayaran'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Setuju'), findsNothing);
  });

  testWidgets('persetujuan S&K dicatat di akun', (tester) async {
    server.termsVersion = '2';
    await tester.pumpWidget(SenadaApp(state: server.app));
    await settle(tester);
    await tapText(tester, 'Setuju');
    expect(server.profile['setujuVersi'], '2');
  });

  testWidgets('keluar lalu masuk lagi', (tester) async {
    final app = server.app;
    await pumpPage(tester, const MainPage(), state: server.app);
    await tapText(tester, 'Profil');
    await tapText(tester, 'Keluar');
    await tapText(tester, 'Ya, Keluar');
    expect(find.text('Kamu belum masuk'), findsOneWidget);
    expect(find.text('Hapus Akun'), findsNothing);
    await tapText(tester, 'Beranda');
    await tapText(tester, 'Akustika Space');
    await tapText(tester, 'Pilih Jadwal');
    expect(app.tab, AppTab.profile);
    await tester.pump(const Duration(seconds: 4));
    await tapText(tester, 'Masuk');
    await signIn(tester, 'salah');
    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
    await signIn(tester);
    expect(find.text('Raka Pratama'), findsOneWidget);
  });

  testWidgets('daftar lalu verifikasi email', (tester) async {
    server.login.email = null;
    server.profile['setujuVersi'] = null;
    final app = server.app..selectTab(AppTab.profile);
    await pumpPage(tester, const MainPage(), state: server.app);
    await tapText(tester, 'Masuk');
    await tapText(tester, 'Belum punya akun? Daftar');
    for (final (index, text) in [
      'Salsa',
      'salsa@example.test',
      'rahasia1',
      'rahasia1',
    ].indexed) {
      await tester.enterText(find.byType(TextField).at(index), text);
    }
    await tester.pump();
    await tapText(
      tester,
      'Aku setuju dengan Syarat & Ketentuan dan Kebijakan Privasi.',
    );
    await tester.tap(find.text('Daftar').last);
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('Cek email kamu'), findsOneWidget);
    expect(app.signedIn, isFalse);
    await tapText(tester, 'Sudah Verifikasi');
    expect(app.signedIn, isTrue);
    expect(server.profile['setujuVersi'], '1');
  });

  testWidgets('hapus akun minta kata sandi lagi', (tester) async {
    final app = server.app..selectTab(AppTab.profile);
    await pumpPage(tester, const MainPage(), state: server.app);
    await tapText(tester, 'Hapus Akun');
    await tester.enterText(find.byType(TextField), 'salah');
    await tester.pump();
    await tapText(tester, 'Hapus Akun Permanen');
    expect(server.changes, isNot(contains(('DELETE /akun', null))));
    await tester.enterText(find.byType(TextField), 'rahasia');
    await tester.pump();
    await tapText(tester, 'Hapus Akun Permanen');
    expect(server.changes, contains(('DELETE /akun', null)));
    expect(app.signedIn, isFalse);
  });

  testWidgets('edit profil menolak nomor yang salah', (tester) async {
    await pumpPage(tester, const MainPage(), state: server.app);
    await tapText(tester, 'Profil');
    await tester.tap(find.bySemanticsLabel('Edit Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, ' Raka ');
    await tester.enterText(find.byType(TextField).last, '0812');
    await tester.pumpAndSettle();
    await tapText(tester, 'Simpan Perubahan');
    expect(find.text('Contoh: 0812-3456-7890.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '0812-1111-2222');
    await tester.pumpAndSettle();
    await tapText(tester, 'Simpan Perubahan');
    expect(server.profile['nama'], 'Raka');
    expect(server.profile['noHp'], '081211112222');
  });

  testWidgets('kirim pertanyaan lalu lanjut ngobrol', (tester) async {
    await pumpPage(tester, const HelpPage(), state: server.app);
    await tapText(tester, 'Boleh datang telat?');
    expect(find.textContaining('15 menit'), findsOneWidget);
    await tapText(tester, 'Hubungi Kami');
    await tapText(tester, 'Pilih booking');
    await tapText(tester, 'SND-3012-112\nSenada Studio Kemang');
    await tester.enterText(find.byType(TextField), 'Halo');
    await tester.pumpAndSettle();
    await tapText(tester, 'Kirim');
    expect(find.text('Tim Senada'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Satu lagi');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Kirim pesan'));
    await settle(tester);
    await tester.pumpAndSettle();
    final messages = server.chats.single['pesan'] as List;
    expect(messages, hasLength(2));
    messages.add({'dari': 'tim', 'teks': 'Halo, Raka', 'pada': 2});
    server.app.touch({'percakapan'});
    await settle(tester);
    expect(find.text('Halo, Raka'), findsOneWidget);
  });

  testWidgets('pengaturan dan ulasan', (tester) async {
    await pumpPage(tester, const NotificationSettingsPage(), state: server.app);
    await tapText(tester, 'Promo');
    expect(server.profile['notif'], {'promo': false});
    await pumpPage(tester, const MyReviewsPage(), state: server.app);
    expect(find.text('Sudah Diulas (2)'), findsOneWidget);
    expect(find.text('Disembunyikan'), findsOneWidget);
  });

  testWidgets('studio yang dibuka masuk Terakhir Dilihat', (tester) async {
    await pumpPage(tester, const ViewedPage(), state: server.app);
    await tapText(tester, 'Melodi Hub');
    expect(server.profile['dilihat'].first['studioId'], 'melodi');
    expect(server.profile['dilihat'], hasLength(2));
  });

  testWidgets('muat di semua ukuran layar', (tester) async {
    final app = server.app..selectTab(AppTab.profile);
    server.chats.add({
      'id': 'bantuan-1',
      'topik': 'Jadwal',
      'status': 'diproses',
      'pesan': [
        {'dari': 'penyewa', 'teks': 'Aman?', 'pada': 1},
        {'dari': 'tim', 'teks': 'Aman, jadwalmu sudah pindah.', 'pada': 2},
      ],
    });
    for (final page in [
      const MainPage(),
      const EditProfilePage(),
      const NotificationSettingsPage(),
      const SecurityPage(),
      const ViewedPage(),
      const MyReviewsPage(),
      const HelpPage(),
      SupportPage(order: Order.fromJson(server.bookings.first)),
      const SupportChatPage('bantuan-1'),
      const LegalPage.terms(),
      const LegalPage.privacy(),
      const LoginPage(),
      const RegisterPage(),
      const ForgotPasswordPage(),
      const VerifyEmailPage(),
    ]) {
      await expectFits(tester, page, state: server.app);
    }
    await app.login.signOut();
    await expectFits(tester, const MainPage(), state: server.app);
  });
}
