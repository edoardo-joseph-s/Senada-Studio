import 'package:flutter_test/flutter_test.dart';
import 'package:senada_studio/data/sample_studios.dart';
import 'package:senada_studio/models/review.dart';
import 'package:senada_studio/pages/equipment_page.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/reviews_page.dart';
import 'package:senada_studio/pages/studio_detail_page.dart';

import 'helpers.dart';

void main() {
  const studio = SampleStudios.akustika;

  test('sebaran bintang cocok dengan rata-rata', () {
    expect(ratingSpread(4.9, 128), [118, 7, 3, 0, 0]);
    for (final s in SampleStudios.all) {
      final spread = ratingSpread(s.rating, s.reviewCount);
      expect(spread.every((n) => n >= 0), isTrue, reason: s.name);
      final mean =
          [for (final (i, n) in spread.indexed) (5 - i) * n]
              .reduce((a, b) => a + b) /
          s.reviewCount;
      expect(mean, closeTo(s.rating, 0.05), reason: s.name);
    }
  });

  testWidgets('dari Home ke detail, ulasan, lalu lapor', (tester) async {
    await pumpPage(tester, const MainPage());
    await tapText(tester, 'Akustika Space');
    expect(find.text(studio.title), findsOneWidget);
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
    await tester.tap(find.bySemanticsLabel('Foto 1 dari 6'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 6'), findsNWidgets(2));
    await tester.tap(find.bySemanticsLabel('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 6'), findsOneWidget);
  });

  testWidgets('studio tutup tidak bisa dipesan', (tester) async {
    await pumpPage(tester, const StudioDetailPage(SampleStudios.nadaKita));
    expect(find.text('Sedang tidak tersedia'), findsOneWidget);
    expect(find.text('Pilih Jadwal'), findsNothing);
  });

  testWidgets('muat di semua ukuran layar', (tester) async {
    await expectFits(tester, const StudioDetailPage(studio));
    await expectFits(tester, const StudioDetailPage(SampleStudios.nadaKita));
    await expectFits(tester, const ReviewsPage(studio));
    await expectFits(tester, const EquipmentPage(studio));
  });
}
