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
import '../widgets/booking_parts.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';

const allStudios = 'Semua studio';
const allAreas = 'Semua area';
const panelAreas = [
  allAreas,
  'Jakarta Barat',
  'Jakarta Selatan',
  'Tangerang',
  'Depok',
];

/// Bulan yang punya booking, terbaru dulu.
List<String> bookingMonths(Iterable<PanelBooking> bookings) {
  final months = {
    for (final b in bookings) DateTime(b.start.year, b.start.month),
  }.toList()..sort((a, b) => b.compareTo(a));
  return [for (final month in months) month.monthLongLabel];
}

List<List<Object>> bookingCsv(List<PanelBooking> bookings) => [
  ['Kode', 'Penyewa', 'Studio', 'Ruangan', 'Jadwal', 'Total', 'Status'],
  for (final b in bookings)
    [
      b.code,
      b.customer,
      b.studio.panelName,
      b.roomLabel,
      b.scheduleLabel,
      b.pricing.total,
      b.statusLabel,
    ],
];

/// Semua booking untuk tim Senada.
class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key});

  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage> {
  OrderStatus? _status;
  String _query = '';
  String? _month;
  String _studio = allStudios;
  String _area = allAreas;
  int _resets = 0;

  @override
  Widget build(BuildContext context) {
    final all = context.admin.bookings;
    final months = bookingMonths(all);
    final month = _month ?? context.admin.now().monthLongLabel;
    final shown = [
      for (final b in all)
        if ((_status == null || b.status == _status) &&
            b.start.monthLongLabel == month &&
            (_studio == allStudios || b.studio.panelName == _studio) &&
            (_area == allAreas || b.studio.city.startsWith(_area)) &&
            b.matches(_query))
          b,
    ];
    final unpaid = all.where((b) => b.status == OrderStatus.unpaid).length;
    return PanelScaffold(
      title: 'Booking',
      area: PanelArea.booking,
      children: [
        ToolRow(
          start: [
            FilterTabs<OrderStatus?>(
              {
                null: 'Semua',
                OrderStatus.unpaid: 'Belum Bayar ($unpaid)',
                for (final status in const [
                  OrderStatus.active,
                  OrderStatus.done,
                  OrderStatus.noShow,
                  OrderStatus.cancelled,
                  OrderStatus.expired,
                ])
                  status: status.label,
              },
              selected: _status,
              onSelected: (status) => setState(() => _status = status),
            ),
          ],
          end: [CsvButton('booking', rows: () => bookingCsv(shown))],
        ),
        ToolRow(
          start: [
            PanelSearch(
              key: ValueKey(_resets),
              hint: 'Kode, nama, atau email',
              onChanged: (text) => setState(() => _query = text),
            ),
            PanelDropdown(
              months,
              selected: month,
              onSelected: (value) => setState(() => _month = value),
            ),
            PanelDropdown(
              [
                allStudios,
                ...{for (final b in all) b.studio.panelName},
              ],
              selected: _studio,
              onSelected: (value) => setState(() => _studio = value),
            ),
            PanelDropdown(
              panelAreas,
              selected: _area,
              onSelected: (value) => setState(() => _area = value),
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
                  _status = null;
                  _query = '';
                  _month = null;
                  _studio = allStudios;
                  _area = allAreas;
                  _resets++;
                }),
              ),
            ],
          )
        else
          BookingTable(shown),
      ],
    );
  }
}

/// Kode yang tidak ada, mis. dari alamat yang salah ketik.
class BookingMissing extends StatelessWidget {
  const BookingMissing({super.key});

  @override
  Widget build(BuildContext context) => PanelScaffold(
    title: 'Booking nggak ketemu',
    back: true,
    children: [
      EmptyPanel(
        icon: 'search',
        title: 'Booking nggak ketemu',
        text: 'Cek lagi kodenya, lalu cari dari daftar booking.',
        actions: [
          PanelButton(
            'Ke Daftar Booking',
            onPressed: () => context.goTo('/booking'),
          ),
        ],
      ),
    ],
  );
}

class BookingDetailPage extends StatelessWidget {
  const BookingDetailPage(this.code, {super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final booking = admin.booking(code);
    if (booking == null) return const BookingMissing();
    final studio = booking.studio;
    final visits = admin.bookings
        .where((b) => b.customer == booking.customer)
        .length;
    return PanelScaffold(
      title: code,
      back: true,
      area: PanelArea.booking,
      children: [
        TwoColumns(
          main: [
            PanelCard(
              title: booking.customer,
              text:
                  'Dipesan lewat aplikasi, ${booking.bookedAt.dateLabel}, '
                  '${booking.bookedAt.timeLabel}',
              trailing: BookingStatus(booking),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.lg,
                  children: [
                    for (final (label, value) in [
                      ('Kontak', '0812-xxxx-xxxx\n${booking.email}'),
                      ('Riwayat', '$visits booking'),
                      ('Pembayaran', 'QRIS'),
                    ])
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpace.xs,
                          children: [PanelCaption(label), PanelText(value)],
                        ),
                      ),
                  ],
                ),
              ],
            ),
            PanelCard(
              title: 'Jadwal dan studio',
              children: [
                Row(
                  spacing: AppSpace.lg,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                      child: Image.asset(
                        studio.photo,
                        width: 120,
                        height: 88,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpace.xs,
                        children: [
                          PanelText(studio.panelName, strong: true),
                          PanelText(booking.roomLabel, muted: true),
                          PanelText(
                            '${booking.start.longLabel} · ${booking.timeRange} '
                            '($sessionHours jam)',
                          ),
                        ],
                      ),
                    ),
                    PanelButton.outline(
                      'Lihat Studio',
                      onPressed: () => context.open('/studio/${studio.slug}'),
                    ),
                  ],
                ),
              ],
            ),
            PanelCard(
              title: 'Catatan penyewa',
              text: 'Ditulis penyewa saat memilih jadwal',
              spacing: AppSpace.sm,
              children: [
                PanelText(
                  booking.note.isEmpty ? 'Nggak ada catatan.' : booking.note,
                ),
              ],
            ),
            PanelCard(
              title: 'Riwayat booking',
              children: [Timeline(_history(booking))],
            ),
            _TeamNotes(booking),
          ],
          side: [
            _PaymentCard(booking),
            PanelCard(
              title: 'Tindakan',
              spacing: AppSpace.md,
              children: _actions(context, booking),
            ),
          ],
        ),
      ],
    );
  }

  List<TimelineStep> _history(PanelBooking b) {
    String time(DateTime date) => '${date.dateLabel}, ${date.timeLabel}';
    TimelineStep step(String title, String text, {bool done = true}) =>
        (title: title, text: text, done: done);
    final end = b.end.timeLabel;
    return [
      step('Booking dibuat', '${time(b.bookedAt)} · slot ditahan 5 menit'),
      if (b.status == OrderStatus.unpaid)
        step(
          'Menunggu pembayaran',
          'Slot dilepas otomatis kalau lewat 5 menit',
          done: false,
        ),
      if (b.status == OrderStatus.expired ||
          b.status == OrderStatus.checking ||
          b.status == OrderStatus.cancelled && b.paidAt == null)
        step(
          b.status == OrderStatus.cancelled
              ? 'Booking dibatalkan'
              : 'Waktu bayar habis',
          b.status == OrderStatus.cancelled
              ? 'Belum dibayar, slot dilepas'
              : 'Lewat 5 menit, jadi slot dilepas lagi',
        ),
      if (b.status == OrderStatus.checking)
        step(
          'Uang masuk setelah batas bayar',
          'Menunggu keputusan tim',
          done: false,
        ),
      if (b.paidAt case final paidAt?) ...[
        step(
          'Pembayaran QRIS berhasil',
          '${time(paidAt)} · ${rupiah(b.pricing.total)}',
        ),
        if (b.status == OrderStatus.cancelled)
          step(
            'Booking dibatalkan',
            'Slot dilepas dan refund diproses terpisah',
          )
        else
          step('E-ticket dikirim', '${time(paidAt)} · email dan aplikasi'),
        if (b.status == OrderStatus.noShow)
          step(
            'Ditandai tidak datang',
            'Lewat 15 menit dari jam mulai. Sewa tetap dibayar ke studio.',
          )
        else if (b.checkedInAt case final checkedInAt?) ...[
          step(
            'Check-in di studio',
            '${checkedInAt.dayMonth}, jam ${checkedInAt.timeLabel}',
          ),
          b.status == OrderStatus.done
              ? step('Sesi selesai', 'Jam $end')
              : step('Sesi berlangsung', 'Sampai jam $end', done: false),
        ] else if (b.status == OrderStatus.active)
          step(
            'Check-in di studio',
            '${b.start.dayMonth}, dibuka 30 menit sebelum ${b.start.timeLabel}',
            done: false,
          ),
      ],
    ];
  }

  List<Widget> _actions(BuildContext context, PanelBooking booking) {
    final admin = context.admin;
    VoidCallback? edit(VoidCallback action) =>
        context.ifCanEdit(PanelArea.booking, action);
    Widget receipt() => PanelButton.outline(
      'Kirim Struk',
      onPressed: edit(() {
        admin.act('Mengirim struk', booking.code);
        context.toast('Struk dikirim ke email penyewa');
      }),
    );
    switch (booking.status) {
      case OrderStatus.unpaid:
        return [
          PanelButton.outline(
            'Batalkan Booking',
            onPressed: edit(() => _cancelUnpaid(context, booking)),
          ),
          const PanelNote(
            'E-ticket dan tombol Ubah Jadwal muncul setelah dibayar.',
          ),
        ];
      case OrderStatus.active when booking.isPlaying:
        return const [
          PanelNote(
            'Sesi lagi berjalan, jadi booking ini nggak bisa diubah atau '
            'dibatalkan.',
          ),
        ];
      case OrderStatus.active:
        return [
          PanelButton.outline(
            'Ubah Jadwal',
            onPressed: edit(() => _reschedule(context, booking)),
          ),
          PanelButton.outline(
            'Kirim Ulang E-Ticket',
            onPressed: edit(() {
              admin.act('Mengirim ulang e-ticket', booking.code);
              context.toast('E-ticket dikirim ulang');
            }),
          ),
          PanelButton.outline(
            'Batalkan dan Refund',
            onPressed: edit(() => _cancelPaid(context, booking)),
          ),
          const PanelNote(
            'Penyewa bisa mengubah atau membatalkan sendiri sampai H-1.',
          ),
        ];
      case OrderStatus.done:
        return [
          receipt(),
          const PanelNote(
            'Sesi sudah selesai. Penyewa bisa menulis ulasan di aplikasi.',
          ),
        ];
      case OrderStatus.noShow:
        return [
          receipt(),
          const PanelNote(
            'Nggak ada refund karena penyewa tidak datang. Penyewa bilang '
            'datang? Minta studio mengecek dan membatalkan tandanya.',
          ),
        ];
      case OrderStatus.cancelled:
        return [
          if (admin.refundOf(booking) != null)
            PanelButton.outline(
              'Lihat Refund',
              onPressed: () => context.goTo('/refund/${booking.code}'),
            ),
          const PanelNote(
            'Booking yang dibatalkan nggak bisa diaktifkan lagi. Penyewa '
            'perlu pesan ulang.',
          ),
        ];
      case OrderStatus.checking:
        return [
          PanelButton.outline(
            'Periksa Pembayaran',
            onPressed: () => context.goTo('/pembayaran/${booking.code}'),
          ),
          const PanelNote('Uangnya masuk setelah batas bayar lewat.'),
        ];
      case OrderStatus.expired:
        return const [
          PanelNote('Slot sudah dilepas. Penyewa perlu pesan ulang.'),
        ];
    }
  }

  Future<void> _cancelUnpaid(BuildContext context, PanelBooking booking) async {
    final admin = context.admin;
    final confirmed = await showPanelDialog(
      context,
      title: 'Batalkan booking ini?',
      text:
          'Booking belum dibayar, jadi nggak ada refund. Slot langsung '
          'dilepas dan penyewa dapat notifikasi.',
      confirm: 'Batalkan Booking',
      cancel: 'Nggak Jadi',
    );
    if (!confirmed || !context.mounted) return;
    admin.cancelBooking(booking);
    context.toast('Booking dibatalkan, slot dilepas');
  }

  Future<void> _cancelPaid(BuildContext context, PanelBooking booking) async {
    final admin = context.admin;
    const byStudio = 'Studio tutup atau alat rusak';
    const reasons = ['Diminta penyewa', byStudio, 'Terindikasi penipuan'];
    var reason = reasons.first;
    final total = booking.pricing.total;
    // Biaya ikut kembali cuma kalau pembatalannya salah studio.
    int refund() => reason == byStudio ? total : booking.cancelRefund;
    final confirmed = await showPanelDialog(
      context,
      title: 'Batalkan booking ini?',
      text:
          'Slot dilepas dan penyewa dapat notifikasi. Pembatalan nggak bisa '
          'diurungkan.',
      confirm: 'Batalkan Booking',
      cancel: 'Nggak Jadi',
      children: (_, update) => [
        RadioRows(
          {
            for (final option in reasons)
              option: (
                option,
                option == byStudio
                    ? 'Biaya layanan dan aplikasi ikut dikembalikan'
                    : null,
              ),
          },
          label: 'Alasan',
          selected: reason,
          onChanged: (value) {
            reason = value;
            update();
          },
        ),
        SummaryBox([
          InfoRow('Total dibayar', rupiah(total)),
          if (refund() < total)
            InfoRow(
              'Biaya layanan dan aplikasi',
              '−${rupiah(total - refund())}',
            ),
          const Divider(),
          InfoRow('Dikembalikan ke penyewa', rupiah(refund()), strong: true),
        ]),
        const PanelNote(
          'Penyewa diminta mengisi rekening refund di aplikasi dulu. Setelah '
          'itu refund masuk antrean.',
        ),
      ],
    );
    if (!confirmed || !context.mounted) return;
    admin.cancelBooking(booking, reason: reason, refund: refund());
    context.toast('Booking dibatalkan, refund masuk antrean');
  }

  Future<void> _reschedule(BuildContext context, PanelBooking booking) async {
    final admin = context.admin;
    final now = admin.now();
    final dates = {
      for (var i = 0; i <= maxDaysAhead; i++)
        now.dateOnly.addDays(i).shortLabel: now.dateOnly.addDays(i),
    };
    final hours = [for (var hour = 10; hour <= 20; hour++) '$hour:00'];
    var date = dates.keys.last;
    var hour = booking.start.timeLabel;
    DateTime start() =>
        dates[date]!.add(Duration(hours: int.parse(hour.split(':').first)));
    bool free() =>
        start().isAfter(now) &&
        start() != booking.start &&
        admin.isFree(booking.studio, booking.room, start(), except: booking);
    final confirmed = await showPanelDialog(
      context,
      title: 'Ubah jadwal',
      confirm: 'Simpan Jadwal',
      canConfirm: free,
      children: (_, update) => [
        InfoRow('Booking', '${booking.customer} · ${booking.code}'),
        InfoRow(
          'Jadwal lama',
          '${booking.start.weekdayDayMonth} · ${booking.timeRange}',
        ),
        FieldPair(
          PanelSelect(
            'Tanggal baru',
            dates.keys.toList(),
            selected: date,
            onSelected: (value) {
              date = value;
              update();
            },
          ),
          PanelSelect(
            'Jam mulai',
            hours,
            selected: hour,
            onSelected: (value) {
              hour = value;
              update();
            },
          ),
        ),
        PanelNote(
          free()
              ? 'Room-nya kosong jam ${timeRangeFrom(start())}. Harganya sama, '
                    'jadi nggak ada selisih biaya. Penyewa langsung dapat '
                    'notifikasi.'
              : 'Jadwal ini nggak bisa dipakai karena sudah lewat, sudah '
                    'dipesan, atau sama dengan jadwal lama. Pilih jam lain.',
        ),
      ],
    );
    if (!confirmed || !context.mounted) return;
    admin.act(
      'Mengubah jadwal booking',
      booking.code,
      () => booking.start = start(),
    );
    context.toast('Jadwal diubah, penyewa sudah dikabari');
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard(this.booking);

  final PanelBooking booking;

  @override
  Widget build(BuildContext context) {
    final pricing = booking.pricing;
    final paid = booking.paidAt != null;
    final (label, kind) = switch (booking.status) {
      OrderStatus.unpaid => ('Menunggu bayar', StatusKind.waiting),
      OrderStatus.checking => ('Perlu dicek', StatusKind.failed),
      OrderStatus.expired => ('Kedaluwarsa', StatusKind.neutral),
      OrderStatus.cancelled when paid => (
        'Dibayar, dibatalkan',
        StatusKind.neutral,
      ),
      OrderStatus.cancelled => ('Belum dibayar', StatusKind.neutral),
      _ => ('Lunas', StatusKind.success),
    };
    return PanelCard(
      title: 'Pembayaran',
      trailing: StatusDot(label, kind),
      spacing: AppSpace.md,
      children: [
        InfoRow('Sewa studio ($sessionHours jam)', rupiah(pricing.rent)),
        InfoRow('Biaya layanan', rupiah(Pricing.serviceFee)),
        InfoRow('Biaya aplikasi', rupiah(Pricing.appFee)),
        InfoRow('PPN (11%)', rupiah(pricing.tax)),
        const Divider(),
        InfoRow('Total', rupiah(pricing.total), strong: true),
        InfoRow(
          'Dibayar',
          paid
              ? '${booking.paidAt!.dayMonth}, ${booking.paidAt!.timeLabel}'
              : '—',
        ),
      ],
    );
  }
}

class _TeamNotes extends StatefulWidget {
  const _TeamNotes(this.booking);

  final PanelBooking booking;

  @override
  State<_TeamNotes> createState() => _TeamNotesState();
}

class _TeamNotesState extends State<_TeamNotes> {
  String _text = '';

  void _save() {
    final admin = context.admin;
    admin.act(
      'Menambah catatan booking',
      widget.booking.code,
      () => widget.booking.notes.add(
        TeamNote(_text.trim(), admin.account!.name, admin.now()),
      ),
    );
    setState(() => _text = '');
    context.toast('Catatan disimpan');
  }

  @override
  Widget build(BuildContext context) {
    final notes = widget.booking.notes;
    return PanelCard(
      title: 'Catatan tim',
      children: [
        if (notes.isEmpty) const PanelCaption('Belum ada catatan lama.'),
        for (final note in notes)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.xxs,
            children: [
              PanelText(note.text),
              PanelCaption(
                '${note.author} · ${note.time.dateLabel}, '
                '${note.time.timeLabel}',
              ),
            ],
          ),
        if (context.admin.access(PanelArea.booking) == PanelAccess.edit) ...[
          PanelField(
            'Tambah catatan',
            key: ValueKey(notes.length),
            hint: 'Cuma tim Senada yang bisa lihat',
            lines: 2,
            onChanged: (text) => setState(() => _text = text),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: PanelButton.outline(
              'Simpan Catatan',
              onPressed: _text.trim().isEmpty ? null : _save,
            ),
          ),
        ],
      ],
    );
  }
}
