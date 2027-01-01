import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_icon.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_bookings.dart';
import '../data/panel_partners.dart';
import '../widgets/booking_parts.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';
import 'studio_actions.dart';

const _hourHeight = 52.0;
const _headHeight = 48.0;

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  DateTime? _date;
  bool _week = false;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final date = _date ?? admin.now().dateOnly;
    final rooms = admin.studio.rooms;
    if (rooms.isEmpty) {
      return PanelScaffold(
        title: 'Jadwal',
        area: PanelArea.schedule,
        children: [
          EmptyPanel(
            icon: 'calendar',
            title: 'Jadwal masih kosong',
            text: 'Tambah room dulu supaya jam bukanya bisa dipesan.',
            actions: [
              PanelButton(
                'Tambah Room',
                onPressed: context.ifCanEdit(
                  PanelArea.studioProfile,
                  () => context.goTo('/room/baru'),
                ),
              ),
            ],
          ),
        ],
      );
    }
    final monday = date.addDays(1 - date.weekday);
    final sunday = monday.addDays(6);
    Widget step(String label, String icon, int days) => IconButton.outlined(
      tooltip: label,
      onPressed: () => setState(() => _date = date.addDays(days)),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(40),
        side: BorderSide(color: context.colors.borderStrong),
      ),
      icon: AppIcon(icon, color: context.colors.textPrimary, size: 16),
    );
    return PanelScaffold(
      title: 'Jadwal',
      area: PanelArea.schedule,
      children: [
        ToolRow(
          start: [
            step(
              _week ? 'Minggu sebelumnya' : 'Hari sebelumnya',
              'chevron_left',
              _week ? -7 : -1,
            ),
            Text(
              _week ? dateRangeLabel(monday, sunday) : date.longLabel,
              style: AppText.subtitle.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
            step(
              _week ? 'Minggu berikutnya' : 'Hari berikutnya',
              'chevron_right',
              _week ? 7 : 1,
            ),
            FilterTabs(
              const {false: 'Hari', true: 'Minggu'},
              selected: _week,
              onSelected: (week) => setState(() => _week = week),
            ),
          ],
          end: [
            PanelButton(
              'Blokir Jam',
              onPressed: context.ifCanEdit(
                PanelArea.schedule,
                () => blockHours(context),
              ),
            ),
          ],
        ),
        if (_week)
          _WeekTable(
            monday,
            onDay: (day) => setState(() {
              _date = day;
              _week = false;
            }),
          )
        else ...[
          const _Legend(),
          _DayCalendar(date),
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Wrap(
      spacing: AppSpace.screen,
      runSpacing: AppSpace.sm,
      children: [
        for (final (label, color) in [
          ('Belum datang', colors.accentSubtle),
          ('Sedang main', colors.accent),
          ('Selesai', colors.surface),
          ('Ditutup', colors.background),
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpace.sm,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(AppSpace.xs),
                  border: color == colors.background
                      ? Border.all(color: colors.borderStrong)
                      : null,
                ),
              ),
              PanelCaption(label),
            ],
          ),
        if (context.admin.access(PanelArea.schedule) == PanelAccess.edit)
          const PanelCaption('Klik jam kosong buat memblokir'),
      ],
    );
  }
}

class _DayCalendar extends StatelessWidget {
  const _DayCalendar(this.date);

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Column(
              children: [
                const SizedBox(height: _headHeight),
                for (var hour = openHour; hour < closeHour; hour++)
                  Container(
                    height: _hourHeight,
                    alignment: Alignment.topCenter,
                    padding: const EdgeInsets.only(top: AppSpace.sm),
                    child: PanelCaption('$hour:00'),
                  ),
              ],
            ),
          ),
          for (final room in context.admin.studio.rooms)
            Expanded(child: _RoomDay(room, date)),
        ],
      ),
    );
  }
}

class _RoomDay extends StatelessWidget {
  const _RoomDay(this.room, this.date);

  final PanelRoom room;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final admin = context.admin;
    final bookings = admin
        .studioSessions(date)
        .where((b) => b.room == room.name);
    final blocks = admin.blocks.where(
      (b) =>
          b.studio == admin.studio.slug &&
          b.room == room.name &&
          b.from.dateOnly == date.dateOnly,
    );
    final canOpen = admin.access(PanelArea.booking) != PanelAccess.none;

    Widget slot(
      DateTime from,
      DateTime to, {
      required String title,
      required String text,
      required Color color,
      Color? textColor,
      bool outlined = false,
      VoidCallback? onTap,
    }) {
      final hours = from.hour + from.minute / 60 - openHour;
      return Positioned(
        top: hours * _hourHeight + AppSpace.xs,
        left: AppSpace.xs,
        right: AppSpace.xs,
        height: to.difference(from).inMinutes / 60 * _hourHeight - AppSpace.sm,
        child: Semantics(
          button: onTap != null,
          child: Material(
            color: color,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.tag),
              side: outlined
                  ? BorderSide(color: colors.borderStrong)
                  : BorderSide.none,
            ),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.xs,
                ),
                child: Text.rich(
                  TextSpan(
                    text: '$title\n',
                    style: AppText.tableStrong.copyWith(
                      color: textColor ?? colors.textPrimary,
                    ),
                    children: [
                      TextSpan(
                        text: text,
                        style: AppText.caption.copyWith(
                          color: textColor ?? colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  overflow: TextOverflow.fade,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: _headHeight,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: Text(
              '${room.name} · ${room.type}',
              overflow: TextOverflow.ellipsis,
              style: AppText.tableStrong.copyWith(color: colors.textPrimary),
            ),
          ),
          SizedBox(
            height: (closeHour - openHour) * _hourHeight,
            child: Stack(
              children: [
                for (var hour = openHour; hour < closeHour; hour++)
                  if (date.add(Duration(hours: hour + 1)).isAfter(admin.now()))
                    Positioned(
                      top: (hour - openHour) * _hourHeight,
                      left: 0,
                      right: 0,
                      height: _hourHeight,
                      child: Semantics(
                        button: true,
                        label: 'Blokir ${room.name} jam $hour:00',
                        child: InkWell(
                          onTap: context.ifCanEdit(
                            PanelArea.schedule,
                            () => blockHours(
                              context,
                              room: room.name,
                              start: date.add(Duration(hours: hour)),
                            ),
                          ),
                        ),
                      ),
                    ),
                for (final block in blocks)
                  slot(
                    block.from,
                    block.to,
                    title: 'Ditutup',
                    text: '${block.hours} · ${block.reason}',
                    color: colors.background,
                    textColor: colors.textSecondary,
                    outlined: true,
                    onTap: context.ifCanEdit(
                      PanelArea.schedule,
                      () => reopenHours(context, block),
                    ),
                  ),
                for (final b in bookings)
                  slot(
                    b.start,
                    b.end,
                    title: b.customer,
                    text: '${b.timeRange} · ${b.sessionLabel}',
                    color: b.isPlaying
                        ? colors.accent
                        : b.status == OrderStatus.active
                        ? colors.accentSubtle
                        : colors.surface,
                    textColor: b.isPlaying ? colors.background : null,
                    onTap: canOpen
                        ? () => context.open('/booking/${b.code}')
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Jumlah sesi per room dari Senin sampai Minggu.
class _WeekTable extends StatelessWidget {
  const _WeekTable(this.monday, {required this.onDay});

  final DateTime monday;
  final ValueChanged<DateTime> onDay;

  static const _slots = (closeHour - openHour) ~/ sessionHours;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final rooms = admin.studio.rooms;
    final days = {
      for (var i = 0; i < 7; i++)
        monday.addDays(i): admin.studioSessions(monday.addDays(i)),
    };
    if (days.values.every((sessions) => sessions.isEmpty)) {
      return const EmptyPanel(
        icon: 'calendar',
        title: 'Belum ada sesi minggu ini',
        text: 'Sesi yang dipesan lewat aplikasi muncul di sini.',
      );
    }
    return PanelTable(
      columns: [
        const PanelColumn('Hari'),
        for (final room in rooms) PanelColumn(room.name, width: 200),
        const PanelColumn('Total', width: 60, end: true),
      ],
      rows: [
        for (final MapEntry(key: day, value: sessions) in days.entries)
          PanelRow([
            PanelText(
              '${weekdaysShort[day.weekday % 7]} ${day.day}',
              strong: true,
            ),
            for (final room in rooms)
              _Filled(sessions.where((b) => b.room == room.name).length),
            '${sessions.length}',
          ], onTap: () => onDay(day)),
      ],
    );
  }
}

class _Filled extends StatelessWidget {
  const _Filled(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      spacing: AppSpace.sm,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.xs,
          children: [
            for (var i = 0; i < _WeekTable._slots; i++)
              Container(
                width: 20,
                height: AppSpace.sm,
                decoration: ShapeDecoration(
                  color: i < count ? colors.accent : colors.border,
                  shape: const StadiumBorder(),
                ),
              ),
          ],
        ),
        PanelCaption('$count/${_WeekTable._slots}'),
      ],
    );
  }
}
