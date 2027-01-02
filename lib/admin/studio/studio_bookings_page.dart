import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
import '../data/panel_bookings.dart';
import '../pages/bookings_page.dart';
import '../../widgets/device.dart';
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
  DateTime? _month;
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
    final today = admin.day(now)?.sessions.length ?? 0;
    final months = bookingMonths(now);
    final month = _month ?? months[1];
    final all = admin.bookingsIn(month);
    if (all.isEmpty && _month == null && admin.bookings.isEmpty) {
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
    final shown = [
      for (final b in all)
        if (_inTab(b, now) &&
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
                _Tab.today: 'Hari ini ($today)',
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
              'booking-${admin.studio.id}',
              rows: () => [
                ['Kode', 'Penyewa', 'Ruangan', 'Jadwal', 'Sewa', 'Status'],
                for (final b in shown)
                  [
                    b.code,
                    b.customer,
                    b.shortRoom,
                    b.scheduleLabel,
                    b.rent,
                    b.status.label,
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
              [for (final month in months) month.monthLongLabel],
              selected: month.monthLongLabel,
              onSelected: (value) => setState(
                () => _month = months.firstWhere(
                  (month) => month.monthLongLabel == value,
                ),
              ),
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
    final b = admin.booking(code);
    if (b == null) return const BookingMissing();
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
                    Expanded(
                      child: TwoLines(
                        b.phone.isEmpty ? 'Belum mengisi nomor' : b.phone,
                        'WhatsApp penyewa, cuma buat urusan sesi ini',
                      ),
                    ),
                    PanelButton.outline(
                      'Hubungi',
                      onPressed: b.phone.isEmpty
                          ? null
                          : () => launchUrl(
                              whatsappUri(b.phone),
                              mode: LaunchMode.externalApplication,
                            ),
                    ),
                  ],
                ),
              ],
            ),
            PanelCard(
              title: 'Jadwal',
              spacing: AppSpace.md,
              children: [
                InfoRow('Ruangan', b.roomLabel),
                InfoRow('Tanggal', b.start.longLabel),
                InfoRow('Jam', '${b.timeRange} (${b.hours} jam)'),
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
            PanelCard(title: 'Riwayat', children: [BookingHistory(b)]),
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
                      InfoRow('Sewa (${b.hours} jam)', rupiah(b.rent)),
                      InfoRow('Komisi Senada', '−${rupiah(b.commission)}'),
                      const Divider(),
                      InfoRow('Kamu terima', rupiah(b.received), strong: true),
                      if (b.payoutDate case final date?)
                        InfoRow('Dicairkan paling cepat', date.shortLabel),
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

  List<Widget> _actions(BuildContext context, PanelBooking b) {
    final late = context.admin.now().isAfter(b.lateLimit);
    return switch (b.status) {
      OrderStatus.playing => [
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
        if (b.reportedArrival)
          const PanelNote('Penyewa melapor kalau sebenarnya datang.'),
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
