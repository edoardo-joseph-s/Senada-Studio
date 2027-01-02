import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
import '../data/panel_bookings.dart';
import '../data/panel_support.dart';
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

  /// Rentang pilihan sendiri, selain itu dihitung mundur dari hari ini.
  (DateTime, DateTime)? _custom;

  Future<void> _choose(String period) async {
    if (period != _pick) {
      setState(() {
        _period = period;
        _custom = null;
      });
      return;
    }
    final today = context.admin.now().dateOnly;
    final dates = {
      for (var i = 29; i >= 0; i--)
        today.addDays(-i).dateLabel: today.addDays(-i),
    };
    final labels = dates.keys.toList();
    var from = labels[labels.length - 7];
    var to = labels.last;
    bool valid() => !dates[from]!.isAfter(dates[to]!);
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
      _custom = (dates[from]!, dates[to]!);
    });
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final now = admin.now();
    final today = now.dateOnly;
    final bookings = admin.bookings;
    final (from, to) =
        _custom ?? (today.addDays(1 - _periods[_period]!), today);
    final days = dayStats(bookings, from, to);
    final yesterday = today.addDays(-1);
    final playing = bookings.where((b) => b.isPlaying).toList();
    final total = days.fold(0, (sum, day) => sum + day.bookings);
    final paid = days.fold(0, (sum, day) => sum + day.paid);
    final amount = days.fold(0, (sum, day) => sum + day.amount);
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
                for (final day in days)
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
                ? 'Kemarin '
                      '${dayStats(bookings, yesterday, yesterday).single.bookings}'
                : 'Rata-rata ${(total / days.length).round()} per hari',
          ),
          ('Nilai transaksi', rupiah(amount), '$paid pembayaran lunas'),
          (
            'Menunggu bayar',
            '${bookings.where((b) => b.status == OrderStatus.unpaid).length}',
            switch (admin.currentRules) {
              final rules? => 'Batas bayar ${rules.payMinutes} menit',
              null => '',
            },
          ),
          (
            'Sesi berlangsung',
            '${playing.length}',
            'Di ${playing.map((b) => b.studioId).toSet().length} studio',
          ),
        ]),
        TwoColumns(
          main: [_WeekChart(dayStats(bookings, today.addDays(-6), today))],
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
                    '${admin.reviews(reported: true).length} ulasan dilaporkan',
                    'Masih tampil di aplikasi',
                    '/ulasan',
                  ),
                  (
                    PanelArea.users,
                    'chat',
                    '${admin.tickets(TicketStatus.open).length} pesan belum dibalas',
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
                  ([...bookings]
                        ..sort((a, b) => b.bookedAt!.compareTo(a.bookedAt!)))
                      .take(5)
                      .toList(),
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
  const _WeekChart(this.week);

  final List<DayStats> week;

  @override
  Widget build(BuildContext context) {
    final busiest = week.reduce((a, b) => b.bookings > a.bookings ? b : a);
    final total = week.fold(0, (sum, day) => sum + day.bookings);
    return PanelCard(
      title: 'Booking 7 hari terakhir',
      text:
          '$total booking'
          '${total == 0 ? '' : ', paling ramai '
                    '${busiest.date.longLabel.split(',').first}'}',
      children: [
        BarChart([
          for (final day in week)
            (
              '${weekdaysShort[day.date.weekday % 7]} ${day.date.day}',
              '${day.bookings}',
              day.bookings,
            ),
        ]),
      ],
    );
  }
}

/// Studio yang paling terisi hari ini.
class _SlotsToday extends StatelessWidget {
  const _SlotsToday();

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final today = admin.now().dateOnly;
    final busy = [
      for (final studio in admin.studios)
        if (studio.published)
          (
            name: studio.name,
            filled: [
              for (final b in admin.bookings)
                if (b.studioId == studio.id &&
                    b.start.dateOnly == today &&
                    b.takesRoom)
                  b.hours,
            ].fold(0, (sum, hours) => sum + hours),
            all:
                studio.rooms.where((room) => room.open).length *
                switch (studio.hoursOn(today)) {
                  (final open, final close) => close - open,
                },
          ),
    ].where((s) => s.all > 0).toList()..sort((a, b) => b.filled - a.filled);
    return PanelCard(
      title: 'Jam terisi hari ini',
      text: 'Dari jam buka semua room',
      children: [
        if (busy.isEmpty) const PanelText('Belum ada studio.', muted: true),
        for (final s in busy.take(6))
          ProgressRow(
            s.name,
            '${s.filled} dari ${s.all} jam',
            (s.filled / s.all).clamp(0, 1).toDouble(),
          ),
      ],
    );
  }
}
