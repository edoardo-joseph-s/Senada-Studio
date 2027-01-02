import 'package:flutter_test/flutter_test.dart';
import 'package:senada_studio/models/studio.dart';
import 'package:senada_studio/pages/equipment_page.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/reviews_page.dart';
import 'package:senada_studio/pages/studio_detail_page.dart';

import 'helpers.dart';

void main() {
  const studio = Studio(id: 'akustika', name: 'Akustika Space');
  const closed = Studio(id: 'nada-kita', name: 'Nada Kita');

  testWidgets('dari Home ke detail, ulasan, lalu lapor', (tester) async {
    await pumpPage(tester, const MainPage());
    await tapText(tester, 'Akustika Space');
    expect(find.text('Dikelola oleh Kelola sendiri'), findsOneWidget);
    await tapText(tester, '(128 ulasan)');
    await tapText(tester, '3');
    expect(find.text('Salsa Amalia'), findsOneWidget);
    expect(find.text('Raka Pratama'), findsNothing);
    await tapText(tester, 'Laporkan');
    await tapText(tester, 'Kata kasar');
    await tapText(tester, 'Kirim Laporan');
    expect(find.text('Laporan terkirim, makasih'), findsOneWidget);
  });

  testWidgets('pratinjau foto bisa dibuka dan ditutup', (tester) async {
    await pumpPage(tester, const StudioDetailPage(studio));
    await tester.tap(find.bySemanticsLabel('Foto 1 dari 2'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsNWidgets(2));
    await tester.tap(find.bySemanticsLabel('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
  });

  testWidgets('studio tutup tidak bisa dipesan', (tester) async {
    await pumpPage(tester, const StudioDetailPage(closed));
    expect(find.text('Sedang tidak tersedia'), findsOneWidget);
    expect(find.text('Pilih Jadwal'), findsNothing);
  });

  testWidgets('muat di semua ukuran layar', (tester) async {
    await expectFits(tester, const StudioDetailPage(studio));
    await expectFits(tester, const StudioDetailPage(closed));
    await expectFits(tester, const ReviewsPage(studio));
    await expectFits(tester, const EquipmentPage(studio));
  });
}
