import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';
import 'package:senada_studio/admin/data/panel_content.dart';

import 'admin_helpers.dart';

void main() {
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('banner kosong ditolak, banner lengkap tersimpan', (
    tester,
  ) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.partner,
      path: '/banner/baru',
    );
    await tap(tester, find.text('Simpan'));
    expect(find.text('Wajib diisi.'), findsNWidgets(4));
    expect(admin.banners, hasLength(3));

    for (final (index, text) in ['Judul baru', 'Isi', 'Buka'].indexed) {
      await tester.enterText(find.byType(EditableText).at(index + 1), text);
    }
    await tap(tester, find.text('Pilih halaman'));
    await tap(tester, find.text('Pesanan').last);
    await tap(tester, find.text('Simpan'));
    expect(admin.banners.last.title, 'Judul baru');
  });

  testWidgets('batal edit nggak mengubah banner', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/banner/slot-malam',
    );
    await tester.enterText(find.byType(EditableText).at(1), 'Diganti');
    await tap(tester, find.text('Batal'));
    expect(admin.banners.first.title, 'Masih ada slot malam ini');
  });

  testWidgets('jadwal promo bisa dibatalkan jadi draf', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/notifikasi/awal-tahun',
    );
    await tap(tester, find.text('Batalkan Jadwal'));
    await tap(tester, find.text('Batalkan Jadwal').last);
    expect(admin.promos.first.status, PromoStatus.draft);
  });

  testWidgets('kebijakan terbit setelah dicek tim hukum', (tester) async {
    final admin = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/konten/syarat',
    );
    await tap(tester, find.text('Terbitkan'));
    await tap(tester, find.text('Terbitkan').last);
    expect(admin.policies.first.published, isFalse);
    await tap(tester, find.text('Teks sudah diperiksa tim hukum'));
    await tap(tester, find.text('Terbitkan').last);
    expect(admin.policies.first.published, isTrue);
    expect(admin.policies.first.version, '1.0');
  });

  testWidgets('tambah kategori menolak nama yang sudah ada', (tester) async {
    final admin = await pumpPanel(tester, role: PanelRole.admin, path: '/area');
    expect(admin.studiosIn('Jakarta Barat'), 5);
    await tap(tester, find.text('Tambah Kategori'));
    final field = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(EditableText),
    );
    await tester.enterText(field, 'podcast');
    await tester.pump();
    expect(find.text('Pilihan ini sudah ada.'), findsOneWidget);
    await tester.enterText(field, 'Podcast Video');
    await tester.pump();
    await tap(tester, find.text('Tambah'));
    expect(admin.categories['Podcast Video'], isTrue);
  });

  for (final path in [
    '/banner',
    '/banner/slot-malam',
    '/notifikasi',
    '/notifikasi?tab=promo',
    '/notifikasi/awal-tahun',
    '/notifikasi/libur-natal',
    '/konten',
    '/konten/privasi',
    '/area',
  ]) {
    testWidgets('$path muat di layar lebar dan sempit', (tester) async {
      for (final size in const [Size(1440, 1000), Size(700, 900)]) {
        await pumpPanel(tester, role: PanelRole.admin, path: path, size: size);
        expect(tester.takeException(), isNull, reason: '$path $size');
      }
    });
  }
}
