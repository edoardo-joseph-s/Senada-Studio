import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';

import 'fake_panel.dart';

void main() {
  testWidgets('room baru wajib lengkap', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/room/baru',
    );
    await tap(tester, find.text('Simpan'));
    expect(find.text('Wajib diisi.'), findsNWidgets(3));
    await tester.enterText(field('Contoh: Room 4'), 'room 1');
    await tester.enterText(field('Berapa orang'), '5');
    await tester.enterText(field('Panjang × lebar'), '4 × 4 m');
    await tester.enterText(field('Contoh: 150000'), '100000');
    await tap(tester, find.text('Simpan'));
    expect(find.text('Sudah ada room dengan nama ini.'), findsOneWidget);
    expect(panel.changes, isEmpty);
    await tester.enterText(field('Contoh: Room 4'), 'Room 4');
    await tap(tester, find.text('Simpan'));
    expect(panel.changes.single.$1, 'PUT /panel/studio/akustika/rooms/baru');
    expect(panel.changes.single.$2, {
      'nama': 'Room 4',
      'tipe': 'Regular',
      'harga': 100000,
      'kapasitas': 5,
      'ukuran': '4 × 4 m',
      'dibuka': true,
    });
  });

  testWidgets('room dengan booking aktif nggak bisa dihapus', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/room/room-1',
    );
    await tap(tester, find.text('Hapus Room'));
    expect(find.textContaining('booking aktif di room'), findsOneWidget);
    await tap(tester, find.text('Hapus Room').last);
    expect(panel.changes, isEmpty);
  });

  testWidgets('alat rusak tersimpan tanpa mengubah alat lain', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.operator,
      path: '/alat',
    );
    await tap(tester, find.text('Drum Set'));
    await tap(tester, find.text('Nggak bisa dipakai'));
    await tap(tester, find.text('Simpan'));
    final gear = panel.changes.single.$2! as List;
    expect(
      [for (final g in gear) (g['nama'], g['kondisi'])],
      [('Drum Set', 'rusak'), ('Gitar Listrik', 'servis')],
    );
  });

  testWidgets('balas ulasan', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/ulasan',
    );
    expect(panel.state.unanswered, hasLength(1));
    await tap(tester, find.text('Balas'));
    await tester.enterText(find.byType(TextField).last, 'Makasih masukannya.');
    await tester.pump();
    await tap(tester, find.text('Kirim Balasan'));
    expect(
      panel.changes.single.$1,
      'POST /panel/studio/akustika/ulasan/SND-1012-001/balas',
    );
    expect(panel.changes.single.$2, {'teks': 'Makasih masukannya.'});
  });

  testWidgets('rekening baru wajib benar dan butuh kata sandi', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/pendapatan',
    );
    await tap(tester, find.text('Ganti Rekening'));
    await tap(tester, find.text('Kirim untuk Dicek'));
    expect(find.text('Wajib diisi.'), findsNWidgets(4));
    expect(panel.changes, isEmpty);
  });
}
