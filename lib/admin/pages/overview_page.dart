import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
import '../data/panel_bookings.dart';
import '../widgets/booking_parts.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';

/// Ringkasan semua studio untuk tim Senada.
class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  static const _today = 'Hari ini';
  static const _pick = 'Pilih tanggal…';
  static const _periods = {
    _today: 1,
    '7 hari terakhir': 7,
    '30 hari terakhir': 30,
  };

  String _period = _today;
  List<DayStats> _days = dayStats.sublist(dayStats.length - 1);

  Future<void> _choose(String period) async {
    if (period != _pick) {
      setState(() {
        _period = period;
        _days = dayStats.sublist(dayStats.length - _periods[period]!);
      });
      return;
    }
    final labels = [for (final day in dayStats) day.date.dateLabel];
    var from = labels[labels.length - 7];
    var to = labels.last;
    bool valid() => labels.indexOf(from) <= labels.indexOf(to);
    final applied = await showPanelDialog(
      context,
      title: 'Pilih rentang tanggal',
      confirm: 'Terapkan',
      canConfirm: valid,
      children: (_, update) => [
        FieldPair(
          PanelSelect(
            'Dari',
            labels,
            selected: from,
            onSelected: (value) {
              from = value;
              update();
            },
          ),
          PanelSelect(
            'Sampai',
            labels,
            selected: to,
            onSelected: (value) {
              to = value;
              update();
            },
          ),
        ),
        if (!valid())
          const PanelNote('Tanggal mulainya harus sebelum tanggal selesai.'),
      ],
    );
    if (!applied || !mounted) return;
    setState(() {
      _period = '$from – $to';
      _days = dayStats.sublist(labels.indexOf(from), labels.indexOf(to) + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final total = _days.fold(0, (sum, day) => sum + day.bookings);
    final paid = _days.fold(0, (sum, day) => sum + day.paid);
    final amount = _days.fold(0, (sum, day) => sum + day.amount);
    final now = admin.now();
    final waitingRefunds = admin.refundCount(RefundStatus.waiting);
    return PanelScaffold(
      title: 'Ringkasan',
      children: [
        ToolRow(
          start: [
            PanelText('${now.longLabel} · ${now.timeLabel}', muted: true),
          ],
          end: [
            PanelDropdown(
              [..._periods.keys, _pick],
              selected: _period,
              onSelected: _choose,
            ),
            CsvButton(
              'laporan-senada',
              label: 'Unduh Laporan',
              rows: () => [
                ['Tanggal', 'Booking', 'Lunas', 'Nilai transaksi'],
                for (final day in _days)
                  [day.date.dateLabel, day.bookings, day.paid, day.amount],
              ],
            ),
          ],
        ),
        StatCards([
          (
            _period == _today ? 'Booking hari ini' : 'Booking',
            '$total',
            _period == _today
                ? 'Kemarin ${dayStats[dayStats.length - 2].bookings}'
                : 'Rata-rata ${(total / _days.length).round()} per hari',
          ),
          ('Nilai transaksi', rupiah(amount), '$paid pembayaran lunas'),
          (
            'Menunggu bayar',
            '${admin.bookings.where((b) => b.status == OrderStatus.unpaid).length}',
            'Batas bayar ${paymentWindow.inMinutes} menit',
          ),
          ('Sesi berlangsung', '9', 'Di 7 studio'),
        ]),
        TwoColumns(
          main: const [_WeekChart()],
          side: [
            PanelCard(
              title: 'Perlu ditangani',
              spacing: AppSpace.sm,
              children: [
                for (final (area, icon, title, text, path) in [
                  (
                    PanelArea.money,
                    'refund',
                    '$waitingRefunds refund menunggu',
                    'Paling lama 7 hari kerja',
                    '/refund',
                  ),
                  (
                    PanelArea.studios,
                    'building',
                    '${admin.waitingApplications} pengajuan studio',
                    'Periksa sebelum tampil di aplikasi',
                    '/studio?tab=pengajuan',
                  ),
                  (
                    PanelArea.studios,
                    'star_outline',
                    '${admin.reportedReviews} ulasan dilaporkan',
                    'Masih tampil di aplikasi',
                    '/ulasan',
                  ),
                  (
                    PanelArea.users,
                    'chat',
                    '${admin.openTickets} pesan belum dibalas',
                    'Balas sebelum 12 jam',
                    '/bantuan',
                  ),
                ])
                  if (admin.access(area) != PanelAccess.none)
                    TaskRow(
                      icon: icon,
                      title: title,
                      text: text,
                      onTap: () => context.goTo(path),
                    ),
              ],
            ),
          ],
        ),
        TwoColumns(
          main: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                PanelHeading(
                  'Booking terbaru',
                  trailing: PanelLink(
                    'Lihat semua',
                    onTap: () => context.goTo('/booking'),
                  ),
                ),
                BookingTable(
                  admin.bookings.take(5).toList(),
                  noun: null,
                  columns: const [
                    BookingColumn.code,
                    BookingColumn.customer,
                    BookingColumn.studio,
                    BookingColumn.status,
                  ],
                ),
              ],
            ),
          ],
          side: const [_SlotsToday()],
        ),
      ],
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final week = dayStats.sublist(dayStats.length - 7);
    final busiest = week.reduce((a, b) => b.bookings > a.bookings ? b : a);
    final total = week.fold(0, (sum, day) => sum + day.bookings);
    return PanelCard(
      title: 'Booking 7 hari terakhir',
      text:
          '$total booking, paling ramai '
          '${busiest.date.longLabel.split(',').first}',
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: AppSpace.lg,
          children: [
            for (final day in week)
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    spacing: AppSpace.sm,
                    children: [
                      Text(
                        '${day.bookings}',
                        style: AppText.caption.copyWith(
                          color: day == week.last
                              ? colors.textPrimary
                              : colors.textSecondary,
                        ),
                      ),
                      Container(
                        height: 180 * day.bookings / busiest.bookings,
                        decoration: BoxDecoration(
                          color: day == week.last
                              ? colors.accent
                              : colors.border,
                          borderRadius: BorderRadius.circular(AppSpace.sm),
                        ),
                      ),
                      Text(
                        '${weekdaysShort[day.date.weekday % 7]} ${day.date.day}',
                        style: AppText.caption.copyWith(
                          color: day == week.last
                              ? colors.textPrimary
                              : colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _SlotsToday extends StatelessWidget {
  const _SlotsToday();

  @override
  Widget build(BuildContext context) => PanelCard(
    title: 'Slot terisi hari ini',
    text: 'Slot 2 jam dari semua room',
    children: [
      for (final MapEntry(key: studio, value: (filled, all))
          in slotsToday.entries)
        ProgressRow(studio, '$filled dari $all', filled / all),
    ],
  );
}
