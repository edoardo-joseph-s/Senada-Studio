import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';

import 'fake_panel.dart';

void main() {
  testWidgets('banner kosong ditolak, banner lengkap tersimpan', (
    tester,
  ) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.partner,
      path: '/banner/baru',
    );
    await tap(tester, find.text('Simpan'));
    expect(find.text('Wajib diisi.'), findsNWidgets(4));
    expect(panel.changes, isEmpty);

    await tester.enterText(field('Judul singkat'), 'Judul baru');
    await tester.enterText(field('Satu kalimat'), 'Isi');
    await tester.enterText(field('Contoh: Lihat Slot'), 'Buka');
    await tap(tester, find.text('Pilih halaman'));
    await tap(tester, find.text('Detail Studio – Melodi Hub').last);
    await tap(tester, find.text('Simpan'));
    final (path, body) = panel.changes.single;
    expect(path, 'PUT /panel/tim/konten/banner');
    final banners = (body! as Json)['isi'] as List;
    expect(banners, hasLength(2));
    expect(banners.last['judul'], 'Judul baru');
    expect(banners.last['tujuan'], 'studio/melodi');
  });

  testWidgets('batal edit nggak mengubah banner', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/banner/0',
    );
    await tester.enterText(field('Judul singkat'), 'Diganti');
    await tap(tester, find.text('Batal'));
    expect(panel.changes, isEmpty);
    expect(find.text('Masih ada slot malam ini'), findsOneWidget);
  });

  testWidgets('kebijakan terbit setelah dicek tim hukum', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.admin,
      path: '/konten/syarat',
    );
    await tester.enterText(find.byType(EditableText).last, 'Teks resmi.');
    await tester.pump();
    await tap(tester, find.text('Terbitkan'));
    await tap(tester, inDialog(find.text('Terbitkan')));
    expect(panel.changes, isEmpty);
    await tap(tester, find.text('Teks sudah diperiksa tim hukum'));
    await tap(tester, inDialog(find.text('Terbitkan')));
    expect(panel.changes.single.$2, {
      'isi': [
        {'judul': 'Booking', 'teks': 'Teks resmi.'},
      ],
      'versi': '1.0',
    });
  });

  testWidgets('pilihan: nama dobel ditolak, yang dipakai nggak terhapus', (
    tester,
  ) async {
    final panel = await pumpPanel(tester, role: PanelRole.admin, path: '/area');
    await tap(tester, find.text('Tambah Kategori'));
    final name = inDialog(find.byType(EditableText));
    await tester.enterText(name, 'podcast');
    await tester.pump();
    expect(find.text('Pilihan ini sudah ada.'), findsOneWidget);
    await tester.enterText(name, 'Podcast Video');
    await tester.pump();
    await tap(tester, find.text('Tambah'));
    final saved = panel.changes.single.$2! as Json;
    expect(saved['kategori'], ['Rehearsal', 'Podcast', 'Podcast Video']);
    expect(saved['area'], ['Jakarta Barat', 'Depok']);

    await tap(tester, find.text('Jakarta Barat'));
    expect(find.byType(Dialog), findsNothing);
    await tap(tester, find.text('Depok'));
    await tap(tester, find.text('Hapus'));
    expect((panel.changes.last.$2! as Json)['area'], ['Jakarta Barat']);
  });

  fits(PanelRole.admin, [
    '/banner',
    '/banner/0',
    '/banner/9',
    '/konten',
    '/konten/syarat',
    '/konten/privasi',
    '/area',
  ]);
}
