import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:senada_studio/admin/admin_state.dart';

import 'fake_panel.dart';

void main() {
  /// Calon mitra: belum punya akses, tapi pendaftarannya ada.
  FakePanel tono(String status) {
    final panel = FakePanel();
    panel.login.email = 'tono@email.example';
    panel.mine.add(panel.application(status));
    return panel;
  }

  testWidgets('isian kosong ditolak, yang lengkap tersimpan per langkah', (
    tester,
  ) async {
    final panel = tono('draft');
    panel.mine.single.addAll({
      'pengelola': '',
      'tentang': '',
      'alamat': '',
      'area': '',
      'kota': '',
      'whatsapp': '',
      'jamBuka': null,
      'kategori': <String>[],
      'rooms': <Json>[],
      'rekening': null,
    });
    await pumpPanel(tester, server: panel);
    await tap(tester, find.text('Lanjut'));
    expect(panel.changes, isEmpty);
    await tester.enterText(
      field('Ceritakan singkat ruangan dan alatnya'),
      'Studio latihan',
    );
    await tester.enterText(field('Alamat lengkap'), 'Jl. Margonda 1');
    await tester.enterText(field('Contoh: Tebet'), 'Beji');
    await tester.enterText(field('08xx'), '081200000000');
    await tester.enterText(field('Contoh: 10:00–22:00'), '22:00-08:00');
    await tap(tester, find.text('Pilih kota'));
    await tap(tester, find.text('Depok').last);
    await tap(tester, find.text('Rehearsal'));
    await tap(tester, find.text('Lanjut'));
    expect(find.textContaining('Tulis seperti'), findsOneWidget);
    await tester.enterText(field('Contoh: 10:00–22:00'), '12:00-21:00');
    await tap(tester, find.text('Lanjut'));
    final saved = panel.changes.single.$2! as Json;
    expect(panel.changes.single.$1, 'PUT /pendaftaran/daftar-1');
    expect([saved['kota'], saved['ajukan']], ['Depok', false]);
    expect((saved['jamBuka'] as Map)['jumat'], [12, 21]);

    // Langkah 2: minimal 1 room.
    await tap(tester, find.text('Tambah Room'));
    await tester.enterText(field('Berapa orang'), '4');
    await tester.enterText(field('Contoh: 150000'), '100000');
    await tester.enterText(field('Contoh: 5 × 6 m'), '4 × 4 m');
    await tap(tester, find.text('Simpan'));
    await tap(tester, find.text('Lanjut'));
    expect((panel.changes.last.$2! as Json)['rooms'], hasLength(1));

    // Langkah 3.
    await tester.enterText(field('Nama sesuai KTP'), 'Mira Santoso');
    await tap(tester, find.text('Pilih bank'));
    await tap(tester, find.text('BCA').last);
    await tester.enterText(field('Ketik nomor rekening'), '1234567890');
    await tester.enterText(
      field('Sama persis dengan di rekening'),
      'Mira Santoso',
    );
    await tap(tester, find.text('Kirim Pengajuan'));
    expect(panel.changes, hasLength(2)); // belum setuju
    await tap(tester, find.textContaining('aku setuju'));
    await tap(tester, find.text('Kirim Pengajuan'));
    final sent = panel.changes.last.$2! as Json;
    expect([sent['ajukan'], sent['pengelola']], [true, 'Mira Santoso']);
  });

  testWidgets('perbaikan dibuka di langkahnya lalu dikirim ulang', (
    tester,
  ) async {
    final panel = tono('perlu_perbaikan');
    await pumpPanel(tester, server: panel);
    await tap(tester, find.text('Perbaiki'));
    await tap(tester, find.text('Simpan, Lanjut Nanti'));
    expect((panel.changes.single.$2! as Json)['ajukan'], isFalse);
    await tap(tester, find.text('Kirim Ulang'));
    expect((panel.changes.last.$2! as Json)['ajukan'], isTrue);
  });

  testWidgets('selama ditinjau datanya nggak bisa diubah', (tester) async {
    final panel = tono('ditinjau');
    await pumpPanel(tester, server: panel, path: '/pendapatan');
    await tap(tester, find.text('Lihat Data'));
    await tap(tester, find.text('Lanjut'));
    await tap(tester, find.text('Lanjut'));
    expect(find.text('Kirim Pengajuan'), findsNothing);
    expect(panel.changes, isEmpty);
  });

  testWidgets('pemilik bisa mendaftarkan studio lain', (tester) async {
    final panel = await pumpPanel(
      tester,
      role: PanelRole.owner,
      path: '/daftar',
    );
    await tap(tester, find.text('Mulai Isi Data'));
    expect(panel.changes.single.$1, 'POST /pendaftaran');
    await tap(tester, find.text('Ke Panel'));
    expect(find.text('Ringkasan'), findsWidgets);
  });

  for (final status in ['draft', 'ditinjau', 'perlu_perbaikan', 'ditolak']) {
    testWidgets('pendaftaran $status muat di layar lebar dan sempit', (
      tester,
    ) async {
      for (final size in const [Size(1440, 1000), Size(390, 844)]) {
        await pumpPanel(tester, server: tono(status), size: size);
        expect(tester.takeException(), isNull, reason: '$status $size');
        final open = find.text('Lihat Data');
        if (open.evaluate().isNotEmpty) await tap(tester, open);
        for (var step = 0; step < 2; step++) {
          if (find.text('Lanjut').evaluate().isEmpty) break;
          await tap(tester, find.text('Lanjut'));
          expect(tester.takeException(), isNull, reason: 'langkah $step $size');
        }
      }
    });
  }
}
