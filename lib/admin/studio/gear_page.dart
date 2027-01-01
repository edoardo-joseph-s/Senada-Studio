import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../../widgets/switch_row.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_gear.dart';
import '../data/panel_partners.dart';
import '../pages/banners_page.dart' show requiredError;
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

/// Alat di tiap room, sama dengan halaman Alat di Ruangan di aplikasi.
class GearPage extends StatefulWidget {
  const GearPage({super.key, this.room});

  /// Room yang dibuka pertama.
  final String? room;

  @override
  State<GearPage> createState() => _GearPageState();
}

class _GearPageState extends State<GearPage> {
  late String? _room = widget.room;

  Future<void> _edit(PanelRoom room, [Gear? gear]) async {
    final admin = context.admin;
    var name = gear?.name ?? '';
    var brand = gear?.brand ?? '';
    var count = gear?.count ?? 1;
    var group = gear?.group ?? gearGroups.first;
    var condition = gear?.condition ?? GearCondition.good;
    var tried = false;
    var delete = false;
    final saved = await showPanelDialog(
      context,
      title: 'Data alat',
      text: 'Perubahan langsung terlihat di halaman Alat di Ruangan.',
      confirm: 'Simpan',
      onConfirm: () {
        tried = true;
        return name.trim().isNotEmpty && count > 0;
      },
      children: (dialog, update) => [
        PanelField(
          'Nama alat',
          text: name,
          hint: 'Contoh: Drum Set',
          maxLength: 40,
          error: requiredError(tried, name),
          onChanged: (text) {
            name = text;
            update();
          },
        ),
        PanelField(
          'Merek dan tipe',
          text: brand,
          hint: 'Contoh: Yamaha Stage Custom',
          maxLength: 60,
          onChanged: (text) => brand = text,
        ),
        FieldPair(
          PanelField(
            'Jumlah',
            text: '$count',
            hint: '1',
            help: 'unit',
            number: true,
            maxLength: 2,
            error: count > 0 ? null : 'Minimal 1 unit.',
            onChanged: (text) {
              count = int.tryParse(text) ?? 0;
              update();
            },
          ),
          PanelSelect(
            'Kategori',
            gearGroups,
            selected: group,
            onSelected: (value) {
              group = value;
              update();
            },
          ),
        ),
        RadioRows(
          {
            GearCondition.good: (GearCondition.good.label, null),
            GearCondition.service: (
              GearCondition.service.label,
              'Tetap tampil, penyewa diberi tahu',
            ),
            GearCondition.broken: (
              GearCondition.broken.label,
              'Disembunyikan dari aplikasi',
            ),
          },
          label: 'Kondisi',
          selected: condition,
          onChanged: (value) {
            condition = value;
            update();
          },
        ),
        if (gear != null)
          Align(
            alignment: Alignment.centerLeft,
            child: PanelLink(
              'Hapus alat',
              onTap: () {
                delete = true;
                Navigator.pop(dialog);
              },
            ),
          ),
      ],
    );
    if (!mounted) return;
    if (delete) return _delete(room, gear!);
    if (!saved) return;
    admin.change(() {
      final item = gear ?? Gear('', '', 1, group);
      item
        ..name = name.trim()
        ..brand = brand.trim()
        ..count = count
        ..group = group
        ..condition = condition
        ..shown = item.shown && condition != GearCondition.broken;
      if (gear == null) room.gear.add(item);
    });
    context.toast('Perubahan disimpan');
  }

  Future<void> _delete(PanelRoom room, Gear gear) async {
    final admin = context.admin;
    final confirmed = await showPanelDialog(
      context,
      title: 'Hapus alat ini?',
      text: 'Alat langsung hilang dari halaman Alat di Ruangan.',
      confirm: 'Hapus',
      width: 440,
      children: (_, _) => [PanelText(gear.name, strong: true)],
    );
    if (!confirmed || !mounted) return;
    admin.change(() => room.gear.remove(gear));
    context.toast('Sudah dihapus');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final rooms = admin.studio.rooms;
    final room =
        rooms.where((r) => r.name == _room).firstOrNull ?? rooms.firstOrNull;
    if (room == null) {
      return const PanelScaffold(
        title: 'Alat',
        area: PanelArea.tools,
        children: [
          EmptyPanel(
            icon: 'tool',
            title: 'Belum ada alat',
            text: 'Tambah room dulu, lalu tulis alat yang ada di dalamnya.',
          ),
        ],
      );
    }
    return PanelScaffold(
      title: 'Alat',
      area: PanelArea.tools,
      children: [
        ToolRow(
          start: [
            FilterTabs(
              {for (final r in rooms) r.name: r.name},
              selected: room.name,
              onSelected: (name) => setState(() => _room = name),
            ),
          ],
          end: [PanelButton('Tambah Alat', onPressed: () => _edit(room))],
        ),
        if (room.gear.isEmpty)
          const EmptyPanel(
            icon: 'tool',
            title: 'Belum ada alat',
            text:
                'Tulis alat di tiap room supaya penyewa tahu apa yang '
                'tersedia.',
          ),
        for (final group in gearGroups)
          if (room.gear.any((g) => g.group == group))
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                PanelHeading(group),
                PanelTable(
                  pageSize: 50,
                  columns: const [
                    PanelColumn('Alat'),
                    PanelColumn('Jumlah', width: 80),
                    PanelColumn('Kondisi', width: 170),
                    PanelColumn('Tampil', width: 60),
                  ],
                  rows: [
                    for (final gear in room.gear.where((g) => g.group == group))
                      PanelRow([
                        gear.brand.isEmpty
                            ? PanelText(gear.name, strong: true)
                            : TwoLines(gear.name, gear.brand),
                        '${gear.count} unit',
                        StatusDot(
                          gear.condition.label,
                          gear.condition == GearCondition.good
                              ? StatusKind.success
                              : StatusKind.failed,
                        ),
                        AppSwitch(
                          label: gear.name,
                          value: gear.shown,
                          onChanged: gear.condition == GearCondition.broken
                              ? null
                              : (on) => admin.change(() => gear.shown = on),
                        ),
                      ], onTap: () => _edit(room, gear)),
                  ],
                ),
              ],
            ),
      ],
    );
  }
}
