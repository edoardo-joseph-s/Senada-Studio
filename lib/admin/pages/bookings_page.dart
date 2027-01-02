import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../../widgets/photo.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
import '../data/panel_bookings.dart';
import '../data/panel_content.dart';
import '../widgets/booking_parts.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';

const allStudios = 'Semua studio';
const allAreas = 'Semua area';

/// Bulan yang bisa dipilih: bulan depan sampai setahun ke belakang.
List<DateTime> bookingMonths(DateTime now) => [
  for (var i = -1; i < 12; i++) DateTime(now.year, now.month - i),
];

List<List<Object>> bookingCsv(List<PanelBooking> bookings) => [
  ['Kode', 'Penyewa', 'Studio', 'Ruangan', 'Jadwal', 'Total', 'Status'],
  for (final b in bookings)
    [
      b.code,
      b.customer,
      b.studio,
      b.roomLabel,
      b.scheduleLabel,
      b.total,
      b.status.label,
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
  DateTime? _month;
  String _studio = allStudios;
  String _area = allAreas;
  int _resets = 0;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final months = bookingMonths(admin.now());
    final month = _month ?? months[1];
    final all = admin.bookingsIn(month);
    final shown = [
      for (final b in all)
        if ((_status == null || b.status == _status) &&
            (_studio == allStudios || b.studio == _studio) &&
            (_area == allAreas || b.city == _area) &&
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
                  OrderStatus.playing,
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
              [for (final month in months) month.monthLongLabel],
              selected: month.monthLongLabel,
              onSelected: (value) => setState(
                () => _month = months.firstWhere(
                  (month) => month.monthLongLabel == value,
                ),
              ),
            ),
            PanelDropdown(
              {allStudios, _studio, for (final b in all) b.studio}.toList(),
              selected: _studio,
              onSelected: (value) => setState(() => _studio = value),
            ),
            PanelDropdown(
              [allAreas, ...admin.options(OptionKind.areas)],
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
    final visits = switch (booking.uid) {
      final uid? => admin.bookingsOf(uid).length,
      null => 1, // akunnya sudah dihapus
    };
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
                  'Dipesan lewat aplikasi, ${booking.bookedAt!.dateLabel}, '
                  '${booking.bookedAt!.timeLabel}',
              trailing: BookingStatus(booking),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.lg,
                  children: [
                    for (final (label, value) in [
                      (
                        'Kontak',
                        [
                          booking.phone,
                          booking.email,
                        ].where((text) => text.isNotEmpty).join('\n'),
                      ),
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
                      child: Photo(booking.studioPhoto, width: 120, height: 88),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpace.xs,
                        children: [
                          PanelText(booking.studio, strong: true),
                          PanelText(booking.roomLabel, muted: true),
                          PanelText(
                            '${booking.start.longLabel} · ${booking.timeRange} '
                            '(${booking.hours} jam)',
                          ),
                        ],
                      ),
                    ),
                    PanelButton.outline(
                      'Lihat Studio',
                      onPressed: () =>
                          context.open('/studio/${booking.studioId}'),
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
              children: [BookingHistory(booking)],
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

  List<Widget> _actions(BuildContext context, PanelBooking booking) {
    VoidCallback? edit(VoidCallback action) =>
        context.ifCanEdit(PanelArea.booking, action);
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
      case OrderStatus.playing:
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
            onPressed: edit(
              () => _send(context, booking, 'tiket', 'E-ticket dikirim ulang'),
            ),
          ),
          PanelButton.outline(
            'Batalkan dan Refund',
            onPressed: edit(() => _cancelPaid(context, booking)),
          ),
          const PanelNote(
            'Penyewa bisa mengubah atau membatalkan sendiri sebelum batas '
            'ubahnya lewat.',
          ),
        ];
      case OrderStatus.done:
        return [
          const PanelNote(
            'Sesi sudah selesai. Penyewa bisa menulis ulasan di aplikasi.',
          ),
        ];
      case OrderStatus.noShow:
        return [
          if (booking.reportedArrival)
            const PanelNote('Penyewa melapor kalau sebenarnya datang.'),
          const PanelNote(
            'Nggak ada refund karena penyewa tidak datang. Penyewa bilang '
            'datang? Minta studio mengecek dan membatalkan tandanya.',
          ),
        ];
      case OrderStatus.cancelled:
        return [
          if (booking.refund != null)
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

  /// Mengubah booking di server. [done] muncul kalau berhasil.
  Future<void> _send(
    BuildContext context,
    PanelBooking booking,
    String action,
    String done, [
    Map<String, Object>? body,
  ]) async {
    final admin = context.admin;
    final ok = await context.attempt(
      () => admin.act('POST', '/bookings/${booking.code}/$action', const {
        'bookings',
        'slots',
      }, body),
    );
    if (ok && context.mounted) context.toast(done);
  }

  Future<void> _cancelUnpaid(BuildContext context, PanelBooking booking) async {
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
    await _send(context, booking, 'batal', 'Booking dibatalkan, slot dilepas', {
      'alasan': 'Diminta penyewa',
    });
  }

  Future<void> _cancelPaid(BuildContext context, PanelBooking booking) async {
    const byStudio = 'Studio tutup atau alat rusak';
    const reasons = ['Diminta penyewa', byStudio, 'Terindikasi penipuan'];
    var reason = reasons.first;
    final total = booking.total;
    // Biaya ikut kembali cuma kalau pembatalannya salah studio.
    int refund() => reason == byStudio
        ? total
        : total - booking.serviceFee - booking.appFee;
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
    await _send(
      context,
      booking,
      'batal',
      'Booking dibatalkan, refund menunggu rekening',
      {'alasan': reason},
    );
  }

  Future<void> _reschedule(BuildContext context, PanelBooking booking) async {
    final admin = context.admin;
    final now = admin.now();
    final dates = {
      for (var i = 0; i <= (admin.currentRules?.maxDaysAhead ?? 7); i++)
        now.dateOnly.addDays(i).shortLabel: now.dateOnly.addDays(i),
    };
    var date = dates.keys.contains(booking.start.shortLabel)
        ? booking.start.shortLabel
        : dates.keys.first;
    int? chosen;
    List<int> free() => [
      for (final hour in admin.freeHours(booking, dates[date]!))
        if (dates[date]!.add(Duration(hours: hour)).isAfter(now)) hour,
    ];
    int? hour() {
      final hours = free();
      return hours.contains(chosen) ? chosen : hours.firstOrNull;
    }

    final confirmed = await showPanelDialog(
      context,
      title: 'Ubah jadwal',
      confirm: 'Simpan Jadwal',
      canConfirm: () => hour() != null,
      // Dialognya ikut dibangun lagi begitu jam kosongnya termuat.
      children: (dialog, update) => [
        if (dialog.admin.isLoading) const SizedBox.shrink(),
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
            [for (final hour in free()) hourLabel(hour)],
            selected: switch (hour()) {
              final hour? => hourLabel(hour),
              null => '',
            },
            onSelected: (value) {
              chosen = int.parse(value.split(':').first);
              update();
            },
          ),
        ),
        PanelNote(
          hour() == null
              ? 'Nggak ada jam kosong di tanggal ini. Pilih tanggal lain.'
              : 'Cuma jam yang masih kosong yang bisa dipilih. Harganya sama, '
                    'dan penyewa langsung dapat notifikasi.',
        ),
      ],
    );
    if (!confirmed || !context.mounted) return;
    await _send(
      context,
      booking,
      'jadwal',
      'Jadwal diubah, penyewa sudah dikabari',
      {'tanggal': dateKey(dates[date]!), 'jam': hour()!},
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard(this.booking);

  final PanelBooking booking;

  @override
  Widget build(BuildContext context) {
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
        InfoRow('Sewa studio (${booking.hours} jam)', rupiah(booking.rent)),
        InfoRow('Biaya layanan', rupiah(booking.serviceFee)),
        InfoRow('Biaya aplikasi', rupiah(booking.appFee)),
        InfoRow('PPN (${booking.taxPercent}%)', rupiah(booking.tax)),
        const Divider(),
        InfoRow('Total', rupiah(booking.total), strong: true),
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

  Future<void> _save() async {
    final admin = context.admin;
    final saved = await context.attempt(
      () => admin.act(
        'POST',
        '/bookings/${widget.booking.code}/catatan',
        const {'bookings'},
        {'teks': _text.trim()},
      ),
    );
    if (!saved || !mounted) return;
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
            maxLength: 500,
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
