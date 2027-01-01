import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
import '../data/panel_bookings.dart';
import '../pages/bookings_page.dart';
import '../widgets/booking_parts.dart';
import '../widgets/panel_parts.dart';
import 'studio_actions.dart';

enum _Tab { all, today, upcoming, done, noShow, cancelled }

/// Booking yang sudah dibayar di studio yang sedang dibuka.
class StudioBookingsPage extends StatefulWidget {
  const StudioBookingsPage({super.key, this.query = ''});

  final String query;

  @override
  State<StudioBookingsPage> createState() => _StudioBookingsPageState();
}

class _StudioBookingsPageState extends State<StudioBookingsPage> {
  static const _allRooms = 'Semua room';

  _Tab _tab = _Tab.all;
  late String _query = widget.query;
  String _room = _allRooms;
  String? _month;
  int _resets = 0;

  bool _inTab(PanelBooking b, DateTime now) => switch (_tab) {
    _Tab.all => true,
    _Tab.today =>
      b.start.dateOnly == now.dateOnly && b.status != OrderStatus.cancelled,
    _Tab.upcoming => b.status == OrderStatus.active && b.start.isAfter(now),
    _Tab.done => b.status == OrderStatus.done,
    _Tab.noShow => b.status == OrderStatus.noShow,
    _Tab.cancelled => b.status == OrderStatus.cancelled,
  };

  /// Yang masih aktif di atas dari yang paling dekat, sisanya dari yang baru.
  static int _order(PanelBooking a, PanelBooking b) {
    final active = a.status == OrderStatus.active;
    if (active != (b.status == OrderStatus.active)) return active ? -1 : 1;
    return active ? a.start.compareTo(b.start) : b.start.compareTo(a.start);
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final now = admin.now();
    final all = admin.studioBookings;
    if (all.isEmpty) {
      return PanelScaffold(
        title: 'Booking',
        area: PanelArea.booking,
        children: [
          EmptyPanel(
            icon: 'ticket',
            title: 'Belum ada booking',
            text:
                'Booking dari aplikasi langsung masuk ke sini begitu dibayar.',
            actions: [
              PanelButton(
                'Lengkapi Studio',
                onPressed: context.ifCanEdit(
                  PanelArea.studioProfile,
                  () => context.goTo('/room'),
                ),
              ),
            ],
          ),
        ],
      );
    }
    final month = _month ?? now.monthLongLabel;
    final shown = [
      for (final b in all)
        if (_inTab(b, now) &&
            b.start.monthLongLabel == month &&
            (_room == _allRooms || b.room == _room) &&
            b.matches(_query))
          b,
    ]..sort(_order);
    return PanelScaffold(
      title: 'Booking',
      area: PanelArea.booking,
      children: [
        ToolRow(
          start: [
            FilterTabs(
              {
                _Tab.all: 'Semua',
                _Tab.today: 'Hari ini (${admin.studioSessions(now).length})',
                _Tab.upcoming: 'Mendatang',
                _Tab.done: 'Selesai',
                _Tab.noShow: 'Tidak Datang',
                _Tab.cancelled: 'Dibatalkan',
              },
              selected: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
          ],
          end: [
            CsvButton(
              'booking-${admin.studio.slug}',
              rows: () => [
                ['Kode', 'Penyewa', 'Ruangan', 'Jadwal', 'Sewa', 'Status'],
                for (final b in shown)
                  [
                    b.code,
                    b.customer,
                    b.shortRoom,
                    b.scheduleLabel,
                    b.pricing.rent,
                    b.statusLabel,
                  ],
              ],
            ),
          ],
        ),
        ToolRow(
          start: [
            PanelSearch(
              key: ValueKey(_resets),
              hint: 'Kode atau nama penyewa',
              text: _query,
              onChanged: (text) => setState(() => _query = text),
            ),
            PanelDropdown(
              [_allRooms, for (final room in admin.studio.rooms) room.name],
              selected: _room,
              onSelected: (value) => setState(() => _room = value),
            ),
            PanelDropdown(
              {now.monthLongLabel, ...bookingMonths(all)}.toList(),
              selected: month,
              onSelected: (value) => setState(() => _month = value),
            ),
          ],
        ),
        if (shown.isEmpty)
          EmptyPanel(
            icon: 'search',
            title: 'Booking nggak ketemu',
            text:
                'Nggak ada booking yang cocok. Coba ganti atau hapus '
                'filternya.',
            actions: [
              PanelButton.outline(
                'Hapus Filter',
                onPressed: () => setState(() {
                  _tab = _Tab.all;
                  _query = '';
                  _room = _allRooms;
                  _month = null;
                  _resets++;
                }),
              ),
            ],
          )
        else
          BookingTable(
            shown,
            pageSize: 8,
            columns: const [
              BookingColumn.code,
              BookingColumn.customer,
              BookingColumn.room,
              BookingColumn.schedule,
              BookingColumn.rent,
              BookingColumn.status,
            ],
          ),
      ],
    );
  }
}

class StudioBookingPage extends StatelessWidget {
  const StudioBookingPage(this.code, {super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    // Kode milik studio lain dianggap tidak ada.
    final b = admin.studioBookings.where((b) => b.code == code).firstOrNull;
    if (b == null) return const BookingMissing();
    final visits = admin.studioBookings
        .where(
          (other) => other.email == b.email && other.start.isBefore(b.start),
        )
        .length;
    final commission = b.pricing.rent * admin.commissionPercent ~/ 100;
    // Pencairan jalan tiap Senin setelah sesinya.
    final paidOut = b.start.dateOnly.addDays(8 - b.start.weekday);
    return PanelScaffold(
      title: code,
      back: true,
      area: PanelArea.booking,
      children: [
        TwoColumns(
          main: [
            PanelCard(
              title: b.customer,
              text: 'Dibayar ${b.paidAt!.dateLabel}, ${b.paidAt!.timeLabel}',
              trailing: BookingStatus(b),
              spacing: AppSpace.md,
              children: [
                Row(
                  spacing: AppSpace.md,
                  children: [
                    const Expanded(
                      child: TwoLines(
                        '0812-xxxx-xxxx',
                        'WhatsApp penyewa, cuma buat urusan sesi ini',
                      ),
                    ),
                    PanelButton.outline(
                      'Hubungi',
                      onPressed: () => context.toast('Membuka WhatsApp'),
                    ),
                  ],
                ),
                InfoRow(
                  'Riwayat di studio ini',
                  visits == 0
                      ? 'Booking pertama'
                      : '$visits booking sebelumnya',
                ),
              ],
            ),
            PanelCard(
              title: 'Jadwal',
              spacing: AppSpace.md,
              children: [
                InfoRow('Ruangan', b.roomLabel),
                InfoRow('Tanggal', b.start.longLabel),
                InfoRow('Jam', '${b.timeRange} ($sessionHours jam)'),
                InfoRow('Batas telat', b.lateLimit.timeLabel),
              ],
            ),
            PanelCard(
              title: 'Catatan penyewa',
              spacing: AppSpace.sm,
              children: [
                PanelText(b.note.isEmpty ? 'Nggak ada catatan.' : b.note),
              ],
            ),
            PanelCard(title: 'Riwayat', children: [Timeline(_history(b))]),
          ],
          side: [
            PanelCard(
              title: 'Pendapatan',
              spacing: AppSpace.md,
              children: b.status == OrderStatus.cancelled
                  ? const [
                      PanelText(
                        'Booking dibatalkan, jadi nggak ada pendapatan dari '
                        'sesi ini.',
                        muted: true,
                      ),
                    ]
                  : [
                      InfoRow(
                        'Sewa ($sessionHours jam)',
                        rupiah(b.pricing.rent),
                      ),
                      InfoRow(
                        'Komisi Senada (${admin.commissionPercent}%)',
                        '−${rupiah(commission)}',
                      ),
                      const Divider(),
                      InfoRow(
                        'Kamu terima',
                        rupiah(b.pricing.rent - commission),
                        strong: true,
                      ),
                      InfoRow('Dicairkan', paidOut.shortLabel),
                    ],
            ),
            PanelCard(
              title: 'Tindakan',
              spacing: AppSpace.md,
              children: _actions(context, b),
            ),
          ],
        ),
      ],
    );
  }

  List<TimelineStep> _history(PanelBooking b) {
    TimelineStep step(String title, String text, {bool done = true}) =>
        (title: title, text: text, done: done);
    return [
      step('Booking dibayar', '${b.paidAt!.dateLabel}, ${b.paidAt!.timeLabel}'),
      if (b.status == OrderStatus.cancelled)
        step('Dibatalkan', 'Slot dilepas dan bisa dipesan lagi')
      else if (b.status == OrderStatus.noShow)
        step(
          'Ditandai tidak datang',
          '${b.start.dayMonth}, lewat jam ${b.lateLimit.timeLabel}',
        )
      else ...[
        step(
          'Check-in',
          b.checkedInAt == null
              ? 'Menunggu penyewa datang'
              : '${b.checkedInAt!.dayMonth}, jam ${b.checkedInAt!.timeLabel}',
          done: b.checkedInAt != null,
        ),
        step(
          'Sesi selesai',
          '${b.start.dayMonth}, jam ${b.end.timeLabel}',
          done: b.status == OrderStatus.done,
        ),
      ],
    ];
  }

  List<Widget> _actions(BuildContext context, PanelBooking b) {
    final late = context.admin.now().isAfter(b.lateLimit);
    return switch (b.status) {
      OrderStatus.active when b.isPlaying => [
        PanelButton.outline(
          'Selesaikan Sesi',
          onPressed: context.ifCanEdit(
            PanelArea.checkIn,
            () => finishSession(context, b),
          ),
        ),
        const PanelNote('Sesi selesai otomatis di jam terakhir.'),
      ],
      OrderStatus.active => [
        PanelButton(
          'Check-in Penyewa',
          onPressed: context.ifCanEdit(
            PanelArea.checkIn,
            () => context.goTo('/check-in/${b.code}'),
          ),
        ),
        PanelButton.outline(
          'Tandai Tidak Datang',
          onPressed: late
              ? context.ifCanEdit(
                  PanelArea.checkIn,
                  () => markNoShow(context, b),
                )
              : null,
        ),
        PanelButton.outline(
          'Studio Tidak Bisa',
          onPressed: context.ifCanEdit(
            PanelArea.booking,
            () => cancelByStudio(context, b),
          ),
        ),
        PanelNote(
          late
              ? 'Check-in dan perubahan booking dikerjakan resepsionis atau '
                    'pengelola.'
              : 'Tandai tidak datang baru bisa dipakai setelah batas telat, '
                    '${b.start.dayMonth} jam ${b.lateLimit.timeLabel}.',
        ),
      ],
      OrderStatus.noShow => [
        PanelButton.outline(
          'Batalkan Tanda',
          onPressed: context.ifCanEdit(
            PanelArea.booking,
            () => undoNoShow(context, b),
          ),
        ),
        const PanelNote(
          'Sewa tetap dibayar ke studio. Salah tandai? Pemilik atau pengelola '
          'bisa membatalkannya.',
        ),
      ],
      OrderStatus.cancelled => const [
        PanelNote('Slot sudah dilepas dan refund diurus tim Senada.'),
      ],
      _ => const [
        PanelNote('Sesi sudah selesai. Nggak ada yang perlu dilakukan.'),
      ],
    };
  }
}
