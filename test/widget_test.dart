import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/data/sample_studios.dart';
import 'package:senada_studio/pages/home_page.dart';
import 'package:senada_studio/theme/app_theme.dart';

Future<void> pumpHome(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    MaterialApp(theme: theme ?? AppTheme.light, home: const HomePage()),
  );
  await tester.pump();
}

void main() {
  test('harga diformat dengan titik ribuan', () {
    expect(SampleStudios.gema.priceLabel, 'Rp120.000');
    expect(SampleStudios.gema.shortPriceLabel, 'Rp120 rb');
  });

  testWidgets('menampilkan semua bagian Home', (tester) async {
    await pumpHome(tester);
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
    await pumpHome(tester);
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
    await pumpHome(tester);
    await tester.tap(find.text('Profil'));
    await tester.pump();
    expect(find.text('Halaman Profil belum tersedia'), findsOneWidget);
  });

  // Overflow melempar error, jadi cukup dirender.
  for (final (width, scale) in [(320.0, 1.0), (360.0, 1.3), (430.0, 1.0)]) {
    testWidgets('muat di lebar $width, teks x$scale', (tester) async {
      await pumpHome(tester, size: Size(width, 800), textScale: scale);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('mode gelap', (tester) async {
    await pumpHome(tester, theme: AppTheme.dark);
    expect(tester.takeException(), isNull);
  });
}
