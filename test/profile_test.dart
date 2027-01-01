import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/main.dart';
import 'package:senada_studio/pages/edit_profile_page.dart';
import 'package:senada_studio/pages/help_page.dart';
import 'package:senada_studio/pages/legal_page.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/my_reviews_page.dart';
import 'package:senada_studio/pages/settings_pages.dart';
import 'package:senada_studio/pages/support_page.dart';
import 'package:senada_studio/pages/viewed_page.dart';
import 'package:senada_studio/state/app_state.dart';
import 'package:senada_studio/widgets/app_tab_bar.dart';

import 'helpers.dart';

void main() {
  late AppState app;
  setUp(
    () =>
        app = AppState(clock: () => DateTime(2026, 12, 27, 9, 41))
          ..selectTab(AppTab.profile),
  );
  tearDown(() => app.dispose());

  testWidgets('S&K baru muncul sekali waktu aplikasi dibuka', (tester) async {
    await tester.pumpWidget(SenadaApp(state: app));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baca Dulu'));
    await tester.pumpAndSettle();
    expect(find.text('1. Booking dan pembayaran'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Setuju'), findsNothing);
  });

  testWidgets('keluar lalu masuk lagi', (tester) async {
    await pumpPage(tester, const MainPage(), state: app);
    await tapText(tester, 'Keluar');
    await tapText(tester, 'Ya, Keluar');
    expect(find.text('Kamu belum masuk'), findsOneWidget);
    expect(find.text('Hapus Akun'), findsNothing);
    await tapText(tester, 'Beranda');
    await tapText(tester, 'Akustika Space');
    await tapText(tester, 'Pilih Jadwal');
    expect(app.tab, AppTab.profile);
    await tapText(tester, 'Masuk');
    expect(find.text('Nama Pengguna'), findsOneWidget);
  });

  testWidgets('edit profil menolak nomor yang salah', (tester) async {
    await pumpPage(tester, const MainPage(), state: app);
    await tester.tap(find.bySemanticsLabel('Edit Profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, ' Raka ');
    await tester.enterText(find.byType(TextField).last, '0812');
    await tester.pumpAndSettle();
    await tapText(tester, 'Simpan Perubahan');
    expect(find.text('Nomor HP harus 9–15 angka.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '0812-1111-2222');
    await tester.pumpAndSettle();
    await tapText(tester, 'Simpan Perubahan');
    expect(app.name, 'Raka');
    expect(app.phone, '0812-1111-2222');
  });

  testWidgets('kirim pertanyaan lalu lanjut ngobrol', (tester) async {
    await pumpPage(tester, const HelpPage(), state: app);
    await tapText(tester, 'Boleh datang telat?');
    expect(find.textContaining('15 menit'), findsOneWidget);
    await tapText(tester, 'Hubungi Kami');
    await tapText(tester, 'Pilih booking');
    await tapText(tester, 'SND-3012-112\nSenada Studio');
    await tester.enterText(find.byType(TextField), 'Halo');
    await tester.pumpAndSettle();
    await tapText(tester, 'Kirim');
    expect(find.text('Tim Senada'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Satu lagi');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Kirim pesan'));
    await tester.pumpAndSettle();
    expect(app.supportMessages, hasLength(2));
  });

  testWidgets('pengaturan dan ulasan', (tester) async {
    await pumpPage(tester, const NotificationSettingsPage(), state: app);
    await tapText(tester, 'Promo');
    expect(app.mutedNotifications, isEmpty);
    await pumpPage(tester, const MyReviewsPage(), state: app);
    expect(find.text('Sudah Diulas (3)'), findsOneWidget);
    expect(find.text('Disembunyikan'), findsOneWidget);
  });

  testWidgets('studio yang dibuka masuk Terakhir Dilihat', (tester) async {
    await pumpPage(tester, const ViewedPage(), state: app);
    await tapText(tester, 'Melodi Hub');
    expect(app.viewed.first.studio.name, 'Melodi Hub');
    expect(app.viewed, hasLength(6));
  });

  testWidgets('muat di semua ukuran layar', (tester) async {
    app.sendSupportMessage('Saya sudah pindah jadwal. Aman?');
    for (final page in [
      const MainPage(),
      const EditProfilePage(),
      const NotificationSettingsPage(),
      const SecurityPage(),
      const ViewedPage(),
      const MyReviewsPage(),
      const HelpPage(),
      SupportPage(order: app.orders.first),
      const SupportChatPage(),
      const LegalPage.terms(),
      const LegalPage.privacy(),
    ]) {
      await expectFits(tester, page, state: app);
    }
    app.signOut();
    await expectFits(tester, const MainPage(), state: app);
  });
}
