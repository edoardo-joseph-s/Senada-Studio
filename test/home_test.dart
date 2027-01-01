import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/data/sample_studios.dart';
import 'package:senada_studio/pages/main_page.dart';

import 'helpers.dart';

void main() {
  test('harga diformat dengan titik ribuan', () {
    expect(SampleStudios.gema.priceLabel, 'Rp120.000');
    expect(SampleStudios.gema.shortPriceLabel, 'Rp120 rb');
  });

  testWidgets('menampilkan semua bagian Home', (tester) async {
    await pumpPage(tester, const MainPage());
    for (final text in [
      'Jakarta Barat',
      'Masih ada slot malam ini',
      'Cari studio atau area',
      'Tersedia Hari Ini',
      'Studio Terdekat',
      'Populer & Rating Tertinggi',
      'Jelajahi di Peta',
      'Beranda',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('tombol simpan bisa dinyalakan dan dimatikan', (tester) async {
    await pumpPage(tester, const MainPage());
    final button = find.bySemanticsLabel('Simpan Gema Studio ke Favorit');
    bool? isSaved() => tester
        .widgetList<Semantics>(
          find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                w.properties.label == 'Simpan Gema Studio ke Favorit',
          ),
        )
        .single
        .properties
        .toggled;

    expect(isSaved(), isFalse);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    expect(isSaved(), isTrue);
    await tester.tap(button);
    await tester.pump();
    expect(isSaved(), isFalse);
  });

  testWidgets('tab yang belum ada memberi tahu user', (tester) async {
    await pumpPage(tester, const MainPage());
    await tester.tap(find.text('Profil'));
    await tester.pump();
    expect(find.text('Halaman Profil belum tersedia'), findsOneWidget);
  });

  testWidgets('muat di semua ukuran layar', (tester) async {
    await expectFits(tester, const MainPage());
  });
}
