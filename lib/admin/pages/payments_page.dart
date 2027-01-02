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
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

enum PaymentStatus {
  paid('Lunas', StatusKind.success),
  waiting('Menunggu', StatusKind.waiting),
  failed('Gagal', StatusKind.failed),
  expired('Kedaluwarsa', StatusKind.neutral);

  const PaymentStatus(this.label, this.kind);

  final String label;
  final StatusKind kind;

  static PaymentStatus of(PanelBooking booking) => switch (booking.status) {
    _ when booking.paidAt != null => paid,
    OrderStatus.unpaid => waiting,
    OrderStatus.checking => failed,
    _ => expired,
  };
}

class PaymentsPage extends StatefulWidget {
  const PaymentsPage({super.key});

  @override
  State<PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<PaymentsPage> {
  static const _allDates = 'Semua tanggal';

  PaymentStatus? _status;
  String _query = '';
  String _date = _allDates;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final all = [...admin.bookings]
      ..sort((a, b) => b.bookedAt!.compareTo(a.bookedAt!));
    int count(PaymentStatus status) =>
        all.where((b) => PaymentStatus.of(b) == status).length;
    final shown = [
      for (final b in all)
        if ((_status == null || PaymentStatus.of(b) == _status) &&
            (_date == _allDates || b.bookedAt!.dateLabel == _date) &&
            b.matches(_query))
          b,
    ];
    final late = admin.latePayments;
    final problem = late.firstOrNull;
    void open(PanelBooking b) => context.open(
      b.status == OrderStatus.checking
          ? '/pembayaran/${b.code}'
          : '/booking/${b.code}',
    );
    return PanelScaffold(
      title: 'Pembayaran',
      area: PanelArea.money,
      children: [
        ToolRow(
          start: [
            FilterTabs<PaymentStatus?>(
              {
                null: 'Semua',
                PaymentStatus.paid: 'Lunas',
                PaymentStatus.waiting:
                    'Menunggu (${count(PaymentStatus.waiting)})',
                PaymentStatus.failed: 'Gagal (${count(PaymentStatus.failed)})',
                PaymentStatus.expired: 'Kedaluwarsa',
              },
              selected: _status,
              onSelected: (status) => setState(() => _status = status),
            ),
          ],
          end: [
            CsvButton(
              'pembayaran',
              rows: () => [
                ['Waktu', 'Kode', 'Penyewa', 'Metode', 'Jumlah', 'Status'],
                for (final b in shown)
                  [
                    '${b.bookedAt!.dateLabel} ${b.bookedAt!.timeLabel}',
                    b.code,
                    b.customer,
                    'QRIS',
                    b.total,
                    PaymentStatus.of(b).label,
                  ],
              ],
            ),
          ],
        ),
        if (problem != null)
          PanelAlert(
            '${late.length} pembayaran perlu dicocokkan',
            'Uang ${rupiah(problem.latePayment!.amount)} masuk dari QRIS, tapi '
                'booking ${problem.code} sudah kedaluwarsa.',
            action: PanelButton('Periksa', onPressed: () => open(problem)),
          ),
        ToolRow(
          start: [
            PanelSearch(
              hint: 'Kode booking atau nama',
              onChanged: (text) => setState(() => _query = text),
            ),
            PanelDropdown(
              [
                _allDates,
                ...{for (final b in all) b.bookedAt!.dateLabel},
              ],
              selected: _date,
              onSelected: (value) => setState(() => _date = value),
            ),
          ],
        ),
        if (shown.isEmpty)
          const EmptyPanel(
            icon: 'payment',
            title: 'Belum ada transaksi di sini',
            text: 'Coba ganti filternya.',
          )
        else
          PanelTable(
            noun: 'transaksi',
            pageSize: 8,
            columns: const [
              PanelColumn('Waktu', width: 130),
              PanelColumn('Kode booking', width: 140),
              PanelColumn('Penyewa'),
              PanelColumn('Metode', width: 110),
              PanelColumn('Jumlah', width: 120, end: true),
              PanelColumn('Status', width: 150),
            ],
            rows: [
              for (final b in shown)
                PanelRow([
                  '${b.bookedAt!.dayMonth}, ${b.bookedAt!.timeLabel}',
                  PanelText(b.code, strong: true),
                  b.customer,
                  'QRIS',
                  rupiah(b.total),
                  StatusDot(
                    PaymentStatus.of(b).label,
                    PaymentStatus.of(b).kind,
                  ),
                ], onTap: () => open(b)),
            ],
          ),
      ],
    );
  }
}

/// Uang yang masuk setelah batas bayar lewat.
class MatchPaymentPage extends StatefulWidget {
  const MatchPaymentPage(this.code, {super.key});

  final String code;

  @override
  State<MatchPaymentPage> createState() => _MatchPaymentPageState();
}

class _MatchPaymentPageState extends State<MatchPaymentPage> {
  bool? _activate;

  Future<void> _save(PanelBooking booking, bool activate) async {
    final admin = context.admin;
    final saved = await context.attempt(
      () => admin.act(
        'POST',
        '/bookings/${booking.code}/cocokkan',
        const {'bookings', 'slots'},
        {'keputusan': activate ? 'aktifkan' : 'kembalikan'},
      ),
    );
    if (!saved || !mounted) return;
    context.toast(
      activate
          ? 'Booking ${booking.code} aktif lagi'
          : 'Booking dibatalkan, refund masuk antrean',
    );
    context.goTo('/pembayaran');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final booking = admin.booking(widget.code);
    final payment = booking?.latePayment;
    if (booking == null ||
        payment == null ||
        booking.status != OrderStatus.checking) {
      return PanelScaffold(
        title: 'Cocokkan pembayaran',
        back: true,
        children: [
          EmptyPanel(
            icon: 'check',
            title: 'Nggak ada yang perlu dicocokkan',
            text: 'Pembayaran ${widget.code} sudah beres.',
            actions: [
              PanelButton(
                'Ke Pembayaran',
                onPressed: () => context.goTo('/pembayaran'),
              ),
            ],
          ),
        ],
      );
    }
    final studio = booking.studio;
    final amount = rupiah(payment.amount);
    final free =
        booking.start.isAfter(admin.now()) &&
        admin
            .freeHours(booking, booking.start.dateOnly)
            .contains(booking.start.hour);
    final activate = _activate ?? free;
    return PanelScaffold(
      title: 'Cocokkan pembayaran',
      back: true,
      area: PanelArea.money,
      children: [
        TwoColumns(
          main: [
            PanelCard(
              title: 'Apa yang terjadi',
              children: [
                PanelText(
                  '${booking.customer} bayar setelah batas waktunya lewat. '
                  'Uangnya sudah diterima, tapi slotnya sempat dilepas.',
                ),
                BookingHistory(booking),
              ],
            ),
            PanelCard(
              title: 'Pilih penyelesaian',
              children: [
                RadioRows(
                  {
                    if (free)
                      true: (
                        'Aktifkan lagi booking ini',
                        'Slot $studio ${booking.timeRange} masih kosong. '
                            'E-ticket langsung dikirim.',
                      ),
                    false: (
                      'Kembalikan semua uangnya',
                      '$amount dikirim setelah penyewa mengisi rekening di '
                          'aplikasi, termasuk biaya layanan dan aplikasi.',
                    ),
                  },
                  selected: activate,
                  onChanged: (value) => setState(() => _activate = value),
                ),
                if (!free)
                  const PanelNote(
                    'Slotnya sudah lewat atau dipesan orang lain, jadi cuma '
                    'bisa refund.',
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: PanelButton(
                    'Simpan Keputusan',
                    onPressed: context.ifCanEdit(
                      PanelArea.money,
                      () => _save(booking, activate),
                    ),
                  ),
                ),
              ],
            ),
          ],
          side: [
            PanelCard(
              title: 'Transaksi',
              trailing: const StatusDot('Perlu dicek', StatusKind.failed),
              spacing: AppSpace.md,
              children: [
                InfoRow('ID transaksi', payment.id),
                InfoRow(
                  'Uang masuk pada',
                  '${payment.at.dateLabel}, ${payment.at.timeLabel}',
                ),
                InfoRow('Penyewa', booking.customer),
                InfoRow('Studio', studio),
                InfoRow(
                  'Jadwal',
                  '${booking.start.dayMonth} · ${booking.timeRange}',
                ),
                const Divider(),
                InfoRow('Uang masuk', amount, strong: true),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
