import 'package:material_ui/material_ui.dart';

import '../models/dates.dart';
import '../models/order.dart';
import '../models/studio.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_page.dart';
import '../widgets/order_parts.dart';
import '../widgets/overlays.dart';
import '../widgets/result_page.dart';
import '../widgets/schedule_picker.dart';
import 'navigation.dart';
import 'schedule_page.dart';

class ReschedulePage extends StatefulWidget {
  const ReschedulePage(this.order, {super.key});

  final Order order;

  @override
  State<ReschedulePage> createState() => _ReschedulePageState();
}

class _ReschedulePageState extends State<ReschedulePage> {
  Order get order => widget.order;
  late DateTime _date = order.start.dateOnly;
  int? _hour;

  Future<void> _save(DateTime start) async {
    final confirmed = await showAppDialog(
      context,
      title: 'Ubah jadwal?',
      message: 'Jadwal lama kamu bakal dilepas dan bisa dipesan orang lain.',
      cancel: 'Cek Lagi',
      confirm: 'Ya, Ubah',
      content: DialogRows(
        rows: [..._change(start), ('Ruangan', order.roomLabel)],
        total: ('Selisih biaya', rupiah(0)),
      ),
    );
    if (!confirmed || !mounted) return;
    Order? moved;
    await context.attempt(() async {
      moved = await context.app.reschedule(order, start);
    });
    if (!mounted) return;
    if (moved != null) return context.openResult(_RescheduledPage(moved!));
    setState(() => _hour = null);
    context.app.touch({'slots'});
  }

  List<(String, String)> _change(DateTime start) => [
    ('Jadwal lama', '${order.start.dayMonth} · ${order.timeRange}'),
    (
      'Jadwal baru',
      '${start.dayMonth} · ${timeRangeOf(start, order.pricing.hours)}',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final app = context.app;
    final today = app.now().dateOnly;
    final day = app.schedule(order.studio, _date);
    final picked = _hour == null ? null : _date.add(Duration(hours: _hour!));
    final start = picked == order.start ? null : picked;
    return AppPage(
      title: 'Ubah Jadwal',
      padding: const EdgeInsets.only(top: AppSpace.sm, bottom: AppSpace.xl),
      bottom: Row(
        spacing: AppSpace.lg,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal baru',
                  style: AppText.caption.copyWith(color: colors.textSecondary),
                ),
                Text(
                  start?.weekdayDayMonth ?? 'Pilih jam dulu',
                  style: AppText.title.copyWith(
                    color: start == null
                        ? colors.textMuted
                        : colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: AppButton(
              'Simpan Jadwal',
              padding: AppSpace.lg,
              onPressed: start == null ? null : () => _save(start),
            ),
          ),
        ],
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: StudioSummary(
            order.studio,
            detail: '${order.roomLabel} · ${order.pricing.hours} jam',
          ),
        ),
        CalendarPicker(
          selected: _date,
          first: today.addDays(1),
          last: today.addDays(app.rules?.maxDaysAhead ?? 7),
          onChanged: (value) => setState(() {
            _date = value;
            _hour = null;
          }),
        ),
        SlotPicker(
          day: day,
          error: app.scheduleError(order.studio, _date),
          roomId: order.roomId,
          start: _hour,
          moving: order,
          onChanged: (hour) => setState(() => _hour = hour),
        ),
        if (start != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
            child: RowsCard('Perubahan Jadwal', [
              ..._change(start),
              ('Selisih biaya', rupiah(0)),
            ]),
          ),
      ],
    );
  }
}

class _RescheduledPage extends StatelessWidget {
  const _RescheduledPage(this.order);

  final Order order;

  @override
  Widget build(BuildContext context) {
    return ResultPage(
      icon: 'check',
      title: 'Jadwal sudah diubah',
      message: 'E-Ticket kamu juga sudah diperbarui.',
      actions: [
        AppButton('Lihat Pesanan', onPressed: context.openOrders),
        AppButton.outline('Kembali ke Beranda', onPressed: context.goHome),
      ],
      children: [
        OrderSummaryCard(
          order,
          rows: [('Total Dibayar', '${rupiah(order.pricing.total)} (QRIS)')],
        ),
      ],
    );
  }
}
