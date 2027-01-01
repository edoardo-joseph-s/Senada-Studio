import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/overlays.dart';
import '../../widgets/switch_row.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

/// Area, kategori, tipe room, dan fasilitas yang bisa dipilih di aplikasi.
class PlacesPage extends StatelessWidget {
  const PlacesPage({super.key});

  Future<void> _add(BuildContext context, Map<String, bool> options) async {
    final admin = context.admin;
    var name = '';
    bool exists() => options.keys.any(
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
    admin.act(
      'Menambah pilihan ${name.trim()}',
      'Area & Kategori',
      () => options[name.trim()] = true,
    );
    context.toast('Perubahan disimpan');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final canEdit = admin.access(PanelArea.places) == PanelAccess.edit;
    void set(Map<String, bool> options, String name, bool on) => admin.act(
      '${on ? 'Membuka' : 'Menutup'} pilihan $name',
      'Area & Kategori',
      () => options[name] = on,
    );
    Widget card(
      String title,
      Map<String, bool> options, {
      String? text,
      String? add,
    }) => PanelCard(
      title: title,
      text: text,
      children: [
        Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            for (final MapEntry(key: name, value: on) in options.entries)
              AppChip(
                label: name,
                selected: on,
                onTap: canEdit ? () => set(options, name, !on) : () {},
              ),
          ],
        ),
        if (add != null)
          Align(
            alignment: Alignment.centerLeft,
            child: PanelButton.outline(
              add,
              onPressed: canEdit ? () => _add(context, options) : null,
            ),
          ),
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
                PanelTable(
                  pageSize: admin.areas.length,
                  columns: const [
                    PanelColumn('Area'),
                    PanelColumn('Studio', width: 80, end: true),
                    PanelColumn('Dibuka', width: 60),
                  ],
                  rows: [
                    for (final MapEntry(key: area, value: on)
                        in admin.areas.entries)
                      PanelRow([
                        area,
                        '${admin.studiosIn(area)}',
                        AppSwitch(
                          label: area,
                          value: on,
                          onChanged: canEdit
                              ? (on) => set(admin.areas, area, on)
                              : null,
                        ),
                      ]),
                  ],
                ),
                const PanelCaption(
                  'Area tanpa studio tampil sebagai “belum ada studio” di '
                  'aplikasi.',
                ),
              ],
            ),
          ],
          side: [
            card(
              'Kategori',
              admin.categories,
              text: 'Muncul sebagai filter di Beranda',
              add: 'Tambah Kategori',
            ),
            card('Tipe room', admin.roomTypes),
            card('Fasilitas', admin.facilities, add: 'Tambah Fasilitas'),
          ],
        ),
      ],
    );
  }
}
