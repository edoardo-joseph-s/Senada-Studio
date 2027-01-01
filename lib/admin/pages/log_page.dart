import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../theme/app_theme.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
import '../panel_pages.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

class LogPage extends StatefulWidget {
  const LogPage({super.key});

  @override
  State<LogPage> createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  static const _everyone = 'Semua anggota';
  static const _periods = {
    '7 hari terakhir': 7,
    'Hari ini': 1,
    '30 hari terakhir': 30,
  };

  String _query = '';
  String _by = _everyone;
  String _period = _periods.keys.first;

  /// Halaman yang berhubungan, kalau ada.
  String? _path(String about) => about.startsWith('SND-')
      ? '/booking/$about'
      : switch (teamPages.where((p) => p.label == about).firstOrNull) {
          final page? => '/${page.slug}',
          null => null,
        };

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final from = admin.now().dateOnly.addDays(1 - _periods[_period]!);
    final query = _query.trim().toLowerCase();
    final shown = [
      for (final entry in admin.log)
        if (!entry.time.isBefore(from) &&
            (_by == _everyone || entry.by == _by) &&
            '${entry.by} ${entry.text} ${entry.about}'.toLowerCase().contains(
              query,
            ))
          entry,
    ];
    return PanelScaffold(
      title: 'Log Aktivitas',
      area: PanelArea.rules,
      children: [
        ToolRow(
          start: [
            PanelSearch(
              hint: 'Cari kode atau nama',
              onChanged: (text) => setState(() => _query = text),
            ),
            PanelDropdown(
              [
                _everyone,
                ...{for (final entry in admin.log) entry.by},
              ],
              selected: _by,
              onSelected: (value) => setState(() => _by = value),
            ),
            PanelDropdown(
              _periods.keys.toList(),
              selected: _period,
              onSelected: (value) => setState(() => _period = value),
            ),
          ],
          end: [
            CsvButton(
              'log-aktivitas',
              rows: () => [
                ['Waktu', 'Anggota', 'Aktivitas', 'Terkait'],
                for (final e in shown)
                  [
                    '${e.time.dateLabel} ${e.time.timeLabel}',
                    e.by,
                    e.text,
                    e.about,
                  ],
              ],
            ),
          ],
        ),
        if (shown.isEmpty)
          const EmptyPanel(
            icon: 'file',
            title: 'Belum ada aktivitas di sini',
            text: 'Coba ganti tanggal atau anggotanya.',
          )
        else
          PanelTable(
            pageSize: 20,
            columns: const [
              PanelColumn('Waktu', width: 130),
              PanelColumn('Anggota', width: 150),
              PanelColumn('Aktivitas'),
              PanelColumn('Terkait', width: 150),
            ],
            rows: [
              for (final e in shown)
                PanelRow(
                  [
                    '${e.time.dayMonth}, ${e.time.timeLabel}',
                    e.by,
                    e.text,
                    e.about,
                  ],
                  onTap: switch (_path(e.about)) {
                    final path? => () => context.open(path),
                    null => null,
                  },
                ),
            ],
            footer: const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpace.screen,
                vertical: AppSpace.md,
              ),
              child: PanelCaption(
                'Log disimpan 1 tahun dan nggak bisa diubah siapa pun.',
              ),
            ),
          ),
      ],
    );
  }
}
