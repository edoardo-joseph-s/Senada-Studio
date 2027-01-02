import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_content.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

/// Area, kategori, tipe room, dan fasilitas yang bisa dipilih di aplikasi.
class PlacesPage extends StatelessWidget {
  const PlacesPage({super.key});

  /// Jumlah studio yang memakai pilihan [name].
  int _used(AdminState admin, OptionKind kind, String name) => admin.studios
      .where(
        (s) => switch (kind) {
          OptionKind.areas => s.city == name,
          OptionKind.categories => s.categories.contains(name),
          OptionKind.roomTypes => s.rooms.any((room) => room.type == name),
          OptionKind.facilities => s.facilities.contains(name),
        },
      )
      .length;

  Future<void> _add(BuildContext context, OptionKind kind) async {
    final admin = context.admin;
    final options = admin.options(kind);
    var name = '';
    bool exists() => options.any(
      (option) => option.toLowerCase() == name.trim().toLowerCase(),
    );
    final confirmed = await showPanelDialog(
      context,
      title: 'Tambah pilihan',
      text: 'Pilihan baru langsung bisa dipakai studio dan muncul di filter.',
      confirm: 'Tambah',
      width: 440,
      canConfirm: () => name.trim().isNotEmpty && !exists(),
      children: (_, update) => [
        PanelField(
          'Nama',
          hint: 'Nama pilihan',
          maxLength: 24,
          error: exists() ? 'Pilihan ini sudah ada.' : null,
          onChanged: (text) {
            name = text;
            update();
          },
        ),
      ],
    );
    if (!confirmed || !context.mounted) return;
    final saved = await context.attempt(
      () => admin.saveOptions(kind, [...options, name.trim()]),
    );
    if (saved && context.mounted) context.toast('Perubahan disimpan');
  }

  Future<void> _remove(
    BuildContext context,
    OptionKind kind,
    String name,
  ) async {
    final admin = context.admin;
    final used = _used(admin, kind, name);
    if (used > 0) {
      context.toast('$name masih dipakai $used studio', icon: 'info');
      return;
    }
    final confirmed = await showPanelDialog(
      context,
      title: 'Hapus $name?',
      text: 'Pilihannya hilang dari filter dan isian studio.',
      confirm: 'Hapus',
      width: 440,
    );
    if (!confirmed || !context.mounted) return;
    final saved = await context.attempt(
      () => admin.saveOptions(kind, [
        for (final option in admin.options(kind))
          if (option != name) option,
      ]),
    );
    if (saved && context.mounted) context.toast('Sudah dihapus');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final canEdit = admin.access(PanelArea.places) == PanelAccess.edit;
    final areas = admin.options(OptionKind.areas);
    Widget add(String label, OptionKind kind) => Align(
      alignment: Alignment.centerLeft,
      child: PanelButton.outline(
        label,
        onPressed: canEdit ? () => _add(context, kind) : null,
      ),
    );
    Widget card(String title, OptionKind kind, String button, {String? text}) =>
        PanelCard(
          title: title,
          text: text,
          children: [
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                for (final name in admin.options(kind))
                  AppChip(
                    label: name,
                    selected: true,
                    onTap: canEdit ? () => _remove(context, kind, name) : () {},
                  ),
              ],
            ),
            add(button, kind),
          ],
        );
    return PanelScaffold(
      title: 'Area & Kategori',
      area: PanelArea.places,
      children: [
        TwoColumns(
          sideWidth: 440,
          main: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                const PanelHeading('Area'),
                if (areas.isNotEmpty)
                  PanelTable(
                    pageSize: areas.length,
                    columns: const [
                      PanelColumn('Area'),
                      PanelColumn('Studio', width: 80, end: true),
                    ],
                    rows: [
                      for (final area in areas)
                        PanelRow(
                          [area, '${_used(admin, OptionKind.areas, area)}'],
                          onTap: canEdit
                              ? () => _remove(context, OptionKind.areas, area)
                              : null,
                        ),
                    ],
                  ),
                const PanelCaption(
                  'Klik satu pilihan buat menghapusnya. Yang masih dipakai '
                  'studio nggak bisa dihapus.',
                ),
                add('Tambah Area', OptionKind.areas),
              ],
            ),
          ],
          side: [
            card(
              'Kategori',
              OptionKind.categories,
              'Tambah Kategori',
              text: 'Muncul sebagai filter di Beranda',
            ),
            card('Tipe room', OptionKind.roomTypes, 'Tambah Tipe'),
            card('Fasilitas', OptionKind.facilities, 'Tambah Fasilitas'),
          ],
        ),
      ],
    );
  }
}
