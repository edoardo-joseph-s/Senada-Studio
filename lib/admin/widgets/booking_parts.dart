import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_icon.dart';
import '../admin_shell.dart';
import '../data/panel_bookings.dart';
import 'panel_parts.dart';
import 'panel_table.dart';

StatusKind bookingKind(PanelBooking booking) => switch (booking.status) {
  OrderStatus.unpaid || OrderStatus.checking => StatusKind.waiting,
  OrderStatus.active || OrderStatus.playing => StatusKind.active,
  OrderStatus.done => StatusKind.success,
  OrderStatus.cancelled => StatusKind.failed,
  OrderStatus.noShow || OrderStatus.expired => StatusKind.neutral,
};

/// Status sesi seperti yang dilihat petugas studio.
extension SessionStatus on PanelBooking {
  String get sessionLabel =>
      status == OrderStatus.active ? 'Belum datang' : status.label;
  StatusKind get sessionKind =>
      status == OrderStatus.active ? StatusKind.waiting : bookingKind(this);
}

class BookingStatus extends StatelessWidget {
  const BookingStatus(this.booking, {super.key});

  final PanelBooking booking;

  @override
  Widget build(BuildContext context) =>
      StatusDot(booking.status.label, bookingKind(booking));
}

enum BookingColumn {
  code('Kode', 130),
  customer('Penyewa', 130),
  studio('Studio dan ruangan', null),
  room('Ruangan', null),
  schedule('Jadwal', 110),
  total('Total', 96, end: true),
  rent('Sewa', 96, end: true),
  status('Status', 130);

  const BookingColumn(this.label, this.width, {this.end = false});

  final String label;
  final double? width;
  final bool end;

  Object cell(PanelBooking booking) => switch (this) {
    code => PanelText(booking.code, strong: true),
    customer => booking.customer,
    studio => TwoLines(booking.studio, booking.roomLabel),
    room => booking.shortRoom,
    schedule => TwoLines(booking.start.weekdayDayMonth, booking.timeRange),
    total => rupiah(booking.total),
    rent => rupiah(booking.rent),
    status => BookingStatus(booking),
  };
}

const allBookingColumns = [
  BookingColumn.code,
  BookingColumn.customer,
  BookingColumn.studio,
  BookingColumn.schedule,
  BookingColumn.total,
  BookingColumn.status,
];

class BookingTable extends StatelessWidget {
  const BookingTable(
    this.bookings, {
    super.key,
    this.columns = allBookingColumns,
    this.noun = 'booking',
    this.pageSize = 10,
  });

  final List<PanelBooking> bookings;
  final List<BookingColumn> columns;
  final String? noun;
  final int pageSize;

  @override
  Widget build(BuildContext context) => PanelTable(
    noun: noun,
    pageSize: pageSize,
    columns: [
      for (final column in columns)
        PanelColumn(column.label, width: column.width, end: column.end),
    ],
    rows: [
      for (final booking in bookings)
        PanelRow([
          for (final column in columns) column.cell(booking),
        ], onTap: () => context.open('/booking/${booking.code}')),
    ],
  );
}

typedef TimelineStep = ({String title, String text, bool done});

/// Semua yang terjadi pada satu booking, dicatat server.
class BookingHistory extends StatelessWidget {
  const BookingHistory(this.booking, {super.key});

  final PanelBooking booking;

  @override
  Widget build(BuildContext context) => Timeline([
    for (final step in booking.history)
      (
        title: step.title,
        text: [
          '${step.time.dateLabel}, ${step.time.timeLabel}',
          ?step.by,
        ].join(' · '),
        done: true,
      ),
  ]);
}

/// Urutan kejadian dengan tanda centang untuk yang sudah lewat.
class Timeline extends StatelessWidget {
  const Timeline(this.steps, {super.key});

  final List<TimelineStep> steps;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      spacing: AppSpace.xxs,
      children: [
        for (final (index, step) in steps.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                Column(
                  spacing: AppSpace.xxs,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: step.done ? colors.success : colors.background,
                        border: step.done
                            ? null
                            : Border.all(color: colors.borderStrong),
                      ),
                      child: step.done
                          ? Center(
                              child: AppIcon(
                                'check',
                                color: colors.background,
                                size: 12,
                              ),
                            )
                          : null,
                    ),
                    if (index < steps.length - 1)
                      Expanded(
                        child: Container(width: 1, color: colors.border),
                      ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.xs),
                    child: TwoLines(step.title, step.text),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Grafik batang; batang terakhir yang disorot.
class BarChart extends StatelessWidget {
  const BarChart(this.bars, {super.key});

  /// Nama, tulisan nilainya, dan nilainya.
  final List<(String, String, num)> bars;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Minimal 1 supaya minggu yang masih kosong tetap bisa digambar.
    final highest = bars.fold<num>(1, (a, bar) => a > bar.$3 ? a : bar.$3);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: AppSpace.lg,
      children: [
        for (final (index, (label, text, value)) in bars.indexed)
          Expanded(
            child: MergeSemantics(
              child: Column(
                spacing: AppSpace.sm,
                children: [
                  for (final part in [text, null, label])
                    if (part == null)
                      Container(
                        height: 180 * value / highest,
                        decoration: BoxDecoration(
                          color: index == bars.length - 1
                              ? colors.accent
                              : colors.border,
                          borderRadius: BorderRadius.circular(AppSpace.sm),
                        ),
                      )
                    else
                      Text(
                        part,
                        style: AppText.caption.copyWith(
                          color: index == bars.length - 1
                              ? colors.textPrimary
                              : colors.textSecondary,
                        ),
                      ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Angka-angka utama dalam satu kartu.
class StatCards extends StatelessWidget {
  const StatCards(this.stats, {super.key});

  /// Nama, angka, dan keterangannya.
  final List<(String, String, String)> stats;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.screen),
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, (label, value, text)) in stats.indexed) ...[
              if (index > 0) const VerticalDivider(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.screen,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.xs,
                    children: [
                      PanelText(label, muted: true),
                      Text(
                        value,
                        style: AppText.title.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      PanelCaption(text),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Baris dengan ikon yang membuka halaman lain.
class TaskRow extends StatelessWidget {
  const TaskRow({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Row(
          spacing: AppSpace.md,
          children: [
            AppIcon(icon, color: colors.textSecondary, size: 20),
            Expanded(child: TwoLines(title, text)),
            AppIcon('chevron_right', color: colors.textSecondary, size: 16),
          ],
        ),
      ),
    );
  }
}
