import 'package:material_ui/material_ui.dart';

import 'admin_shell.dart';
import 'admin_state.dart';
import 'widgets/panel_parts.dart';

/// Satu alamat di panel. [builder] menerima bagian alamat setelah [slug],
/// mis. kode booking, dan isi setelah tanda tanya.
class PanelPage {
  const PanelPage(
    this.slug,
    this.label,
    this.builder, {
    this.icon,
    this.group,
    this.area,
    this.badge,
  });

  final String slug;
  final String label;
  final Widget Function(String? id, Map<String, String> query) builder;

  /// Tanpa ikon berarti tidak tampil di menu.
  final String? icon;

  /// Judul kelompok yang muncul di atas menu ini.
  final String? group;
  final PanelArea? area;

  /// Jumlah yang menunggu ditangani.
  final int Function(AdminState admin)? badge;
}

final teamPages = [
  PanelPage('', 'Ringkasan', (_, _) => const _ComingSoon(), icon: 'home'),
];

final studioPages = [
  PanelPage('', 'Ringkasan', (_, _) => const _ComingSoon(), icon: 'home'),
];

class _ComingSoon extends StatelessWidget {
  const _ComingSoon();

  @override
  Widget build(BuildContext context) => const PanelScaffold(
    title: 'Ringkasan',
    children: [
      EmptyPanel(
        icon: 'clock',
        title: 'Ringkasan belum tersedia',
        text: 'Halaman ini dibuat di bagian berikutnya.',
      ),
    ],
  );
}
