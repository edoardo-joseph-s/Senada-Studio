import 'package:material_ui/material_ui.dart';

import '../data/api.dart';
import '../models/dates.dart';
import '../models/order.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';
import 'overlays.dart';
import 'section_header.dart';

/// Kalender satu bulan. Yang bisa dipilih cuma [first] sampai [last].
class CalendarPicker extends StatefulWidget {
  const CalendarPicker({
    super.key,
    required this.selected,
    required this.first,
    required this.last,
    required this.onChanged,
  });

  final DateTime selected;
  final DateTime first;
  final DateTime last;
  final ValueChanged<DateTime> onChanged;

  @override
  State<CalendarPicker> createState() => _CalendarPickerState();
}

class _CalendarPickerState extends State<CalendarPicker> {
  late DateTime _month = DateTime(widget.selected.year, widget.selected.month);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final previous = DateTime(_month.year, _month.month - 1);
    final next = DateTime(_month.year, _month.month + 1);
    final canGoBack = !_month.isBefore(widget.first);
    final canGoNext = !next.isAfter(widget.last);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xs,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pilih Tanggal',
                  style: AppText.title.copyWith(color: colors.textPrimary),
                ),
              ),
              _arrow('chevron_left', 'Bulan sebelumnya', canGoBack, previous),
              Text(
                _month.monthLabel,
                style: AppText.body.copyWith(color: colors.textPrimary),
              ),
              _arrow('chevron_right', 'Bulan berikutnya', canGoNext, next),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.sm,
            ),
            decoration: BoxDecoration(
              border: Border.all(color: colors.border),
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  children: [
                    for (final day in weekdaysShort)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Text(
                          day,
                          textAlign: TextAlign.center,
                          style: AppText.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
                for (
                  var week = 0;
                  week * 7 < _month.weekday % 7 + _daysInMonth;
                  week++
                )
                  TableRow(
                    children: [
                      for (var i = 0; i < 7; i++)
                        _day(week * 7 + i - _month.weekday % 7 + 1),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  int get _daysInMonth => DateTime(_month.year, _month.month + 1, 0).day;

  Widget _arrow(String icon, String label, bool enabled, DateTime month) =>
      Opacity(
        opacity: enabled ? 1 : 0.4,
        child: AppIconButton(
          icon,
          label: label,
          onPressed: enabled ? () => setState(() => _month = month) : null,
        ),
      );

  Widget _day(int day) {
    if (day < 1 || day > _daysInMonth) return const SizedBox(height: 44);
    final colors = context.colors;
    final date = DateTime(_month.year, _month.month, day);
    final enabled = !date.isBefore(widget.first) && !date.isAfter(widget.last);
    final selected = date == widget.selected;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: date.longLabel,
      excludeSemantics: true,
      child: InkResponse(
        onTap: enabled ? () => widget.onChanged(date) : null,
        radius: 22,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? colors.accent : null,
                shape: BoxShape.circle,
              ),
              child: Opacity(
                opacity: enabled ? 1 : 0.4,
                child: FittedBox(
                  child: Text(
                    '$day',
                    style: (selected ? AppText.label : AppText.body).copyWith(
                      color: selected ? colors.background : colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pilihan jam. Satu ketukan memilih satu sesi penuh.
class SlotPicker extends StatelessWidget {
  const SlotPicker({
    super.key,
    required this.day,
    required this.roomId,
    this.error,
    required this.start,
    required this.onChanged,
    this.moving,
  });

  /// `null` selama jadwalnya belum termuat.
  final DaySchedule? day;
  final String roomId;
  final ApiError? error;

  /// Jam mulai yang terpilih.
  final int? start;
  final ValueChanged<int> onChanged;
  final Order? moving;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    final day = this.day;
    if (day == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: LoadState(error, onRetry: context.app.touch),
      );
    }
    final hours = [for (var h = day.open; h < day.close; h++) h];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        const SectionHeader(title: 'Pilih Slot Waktu'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.xs),
                child: Text(
                  'Sewa ${day.hours} jam per sesi. Jam di sebelahnya ikut '
                  'kepilih.',
                  style: caption,
                ),
              ),
              for (var row = 0; row < hours.length; row += 4)
                Row(
                  spacing: AppSpace.sm,
                  children: [
                    for (var i = row; i < row + 4; i++)
                      Expanded(
                        child: i < hours.length
                            ? _slot(context, day, hours[i])
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.xs),
                child: Wrap(
                  spacing: AppSpace.lg,
                  children: [
                    for (final (label, fill, line) in [
                      ('Tersedia', colors.background, colors.borderStrong),
                      ('Dipilih', colors.accent, colors.accent),
                      ('Penuh', colors.surface, colors.border),
                    ])
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpace.sm,
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: fill,
                              border: Border.all(color: line),
                              borderRadius: BorderRadius.circular(AppSpace.xs),
                            ),
                          ),
                          Text(label, style: caption),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _slot(BuildContext context, DaySchedule day, int hour) {
    final colors = context.colors;
    final session = day.sessionStart(roomId, hour, moving: moving);
    final selected =
        start != null && hour >= start! && hour < start! + day.hours;
    final Color fill, line, text;
    if (selected) {
      (fill, line, text) = (colors.accent, colors.accent, colors.background);
    } else if (session == null) {
      (fill, line, text) = (
        colors.surface,
        colors.surface,
        colors.textSecondary,
      );
    } else {
      (fill, line, text) = (
        colors.background,
        colors.borderStrong,
        colors.textPrimary,
      );
    }
    return Semantics(
      button: true,
      enabled: session != null,
      selected: selected,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tag),
          side: BorderSide(color: line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: session == null ? null : () => onChanged(session),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              child: FittedBox(
                child: Text(
                  '$hour:00',
                  style: AppText.body.copyWith(color: text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
