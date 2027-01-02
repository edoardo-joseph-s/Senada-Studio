import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:senada_studio/models/search_filter.dart';
import 'package:senada_studio/models/studio.dart';
import 'package:senada_studio/pages/main_page.dart';
import 'package:senada_studio/pages/map_page.dart';
import 'package:senada_studio/pages/search_page.dart';
import 'package:senada_studio/pages/search_results_page.dart';

import 'fake_server.dart';
import 'helpers.dart';

class _FakeGps extends GeolocatorPlatform {
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.denied;
}

void main() {
  final studios = [
    for (final json in FakeServer().studios)
      if (json['aktif']) Studio.detail(json),
  ];
  List<String> names(SearchFilter filter, [String query = 'Jakarta Barat']) => [
    for (final s in filter.apply(studios, query)) s.name,
  ];

  test('filter dan urutan', () {
    expect(names(const SearchFilter()), hasLength(5));
    expect(
      names(const SearchFilter(sort: StudioSort.rating)).first,
      'Akustika Space',
    );
    expect(
      names(const SearchFilter(sort: StudioSort.cheapest)).first,
      'Melodi Hub',
    );
    expect(names(const SearchFilter(price: PriceRange.low)), isEmpty);
    expect(names(const SearchFilter(price: PriceRange.mid)), hasLength(5));
    expect(
      names(const SearchFilter(capacity: CapacityRange.small)),
      hasLength(2),
    );
    expect(
      names(const SearchFilter(capacity: CapacityRange.medium)),
      hasLength(3),
    );
    expect(names(const SearchFilter(facilities: {'Operator'})), [
      'Akustika Space',
    ]);
    expect(names(const SearchFilter(), 'kemanggisan'), hasLength(3));
  });

  testWidgets('hasil: kategori kosong lalu hapus filter', (tester) async {
    await pumpPage(tester, const SearchResultsPage(query: 'Jakarta Barat'));
    await tester.pump();
    expect(find.text('5 studio ditemukan'), findsOneWidget);
    await pumpPage(
      tester,
      const SearchResultsPage(
        query: 'Jakarta Barat',
        filter: SearchFilter(price: PriceRange.high),
      ),
    );
    await tester.pump();
    expect(find.text('Studio nggak ketemu'), findsOneWidget);
    await tapText(tester, 'Hapus Filter');
    expect(find.text('5 studio ditemukan'), findsOneWidget);
  });

  testWidgets('gagal dimuat lalu pulih sendiri', (tester) async {
    final server = FakeServer()..offline = true;
    await pumpPage(
      tester,
      const SearchResultsPage(query: 'Jakarta Barat'),
      state: server.app,
    );
    expect(find.text('Belum bisa dimuat'), findsOneWidget);
    server.offline = false;
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
    expect(find.text('5 studio ditemukan'), findsOneWidget);
  });

  testWidgets('filter dari Home menghitung studio', (tester) async {
    await pumpPage(tester, const MainPage());
    await tester.tap(find.bySemanticsLabel('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Tampilkan 5 Studio'), findsOneWidget);
    await tapText(tester, 'Operator');
    await tapText(tester, 'Tampilkan 1 Studio');
    expect(find.text('1 studio ditemukan'), findsOneWidget);
  });

  testWidgets('ganti lokasi mengubah isi Home', (tester) async {
    final app = await pumpPage(tester, const MainPage());
    await tapText(tester, 'Jakarta Barat');
    await tapText(tester, 'Depok · belum ada studio');
    expect(app.city, 'Jakarta Barat');
    await tapText(tester, 'Jakarta Selatan');
    expect(app.city, 'Jakarta Selatan');
    expect(find.text('Gema Studio'), findsNothing);
  });

  testWidgets('izin lokasi ditolak', (tester) async {
    GeolocatorPlatform.instance = _FakeGps();
    await pumpPage(tester, const MapPage());
    await tester.tap(find.bySemanticsLabel('Lokasi saya'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Nggak Dulu');
    expect(find.text('Lokasi belum diizinkan'), findsOneWidget);
  });

  testWidgets('pin peta mengganti studio terpilih', (tester) async {
    await pumpPage(tester, const MapPage());
    expect(find.text('Gema Studio'), findsNothing);
    await tester.tap(find.text('Rp120 rb'));
    await tester.pumpAndSettle();
    expect(find.text('Gema Studio'), findsOneWidget);
  });

  testWidgets('muat di semua ukuran layar', (tester) async {
    await expectFits(tester, const SearchPage());
    await expectFits(tester, const SearchResultsPage(query: 'Kemanggisan'));
    await expectFits(tester, const MapPage());
  });
}
