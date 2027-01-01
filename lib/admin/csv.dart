import 'package:material_ui/material_ui.dart';

import '../widgets/overlays.dart';
import 'csv_stub.dart' if (dart.library.js_interop) 'csv_web.dart';
import 'widgets/panel_parts.dart';

/// Isi berkas CSV. Teks yang diawali tanda rumus diberi kutip supaya tidak
/// dijalankan Excel, karena namanya diketik pengguna.
String csvOf(List<List<Object>> rows) => rows
    .map(
      (row) => row
          .map((value) {
            var text = '$value';
            if (value is String && text.startsWith(RegExp(r'[=+\-@\t\r]'))) {
              text = "'$text";
            }
            return '"${text.replaceAll('"', '""')}"';
          })
          .join(','),
    )
    .join('\r\n');

void downloadCsv(BuildContext context, String name, List<List<Object>> rows) {
  // BOM di depan supaya Excel membaca huruf dan tanda baca dengan benar.
  saveFile('$name.csv', '\uFEFF${csvOf(rows)}');
  context.toast('Berkas CSV sedang diunduh');
}

class CsvButton extends StatelessWidget {
  const CsvButton(
    this.name, {
    super.key,
    this.label = 'Unduh CSV',
    required this.rows,
  });

  final String name;
  final String label;
  final List<List<Object>> Function() rows;

  @override
  Widget build(BuildContext context) => PanelButton.outline(
    label,
    onPressed: () => downloadCsv(context, name, rows()),
  );
}
