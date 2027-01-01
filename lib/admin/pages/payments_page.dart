import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_icon.dart';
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
      ..sort((a, b) => b.bookedAt.compareTo(a.bookedAt));
    int count(PaymentStatus status) =>
        all.where((b) => PaymentStatus.of(b) == status).length;
    final shown = [
      for (final b in all)
        if ((_status == null || PaymentStatus.of(b) == _status) &&
            (_date == _allDates || b.bookedAt.dateLabel == _date) &&
            b.matches(_query))
          b,
    ];
    final problem = all
        .where((b) => b.status == OrderStatus.checking)
        .firstOrNull;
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
                    '${b.bookedAt.dateLabel} ${b.bookedAt.timeLabel}',
                    b.code,
                    b.customer,
                    'QRIS',
                    b.pricing.total,
                    PaymentStatus.of(b).label,
                  ],
              ],
            ),
          ],
        ),
        if (problem != null)
          PanelAlert(
            '1 pembayaran perlu dicocokkan',
            'Uang ${rupiah(problem.pricing.total)} masuk dari QRIS, tapi '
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
                ...{for (final b in all) b.bookedAt.dateLabel},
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
                  '${b.bookedAt.dayMonth}, ${b.bookedAt.timeLabel}',
                  PanelText(b.code, strong: true),
                  b.customer,
                  'QRIS',
                  rupiah(b.pricing.total),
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

  void _save(PanelBooking booking, bool activate) {
    final admin = context.admin;
    if (activate) {
      admin.act('Mengaktifkan lagi booking', booking.code, () {
        booking.status = OrderStatus.active;
        booking.paidAt = booking.bookedAt;
      });
    } else {
      booking.paidAt = booking.bookedAt;
      admin.cancelBooking(
        booking,
        reason: 'Bayar setelah batas waktu',
        refund: booking.pricing.total,
      );
    }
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
    if (booking == null || booking.status != OrderStatus.checking) {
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
    final studio = booking.studio.panelName;
    final amount = rupiah(booking.pricing.total);
    final free = admin.isFree(booking.studio, booking.room, booking.start);
    final activate = _activate ?? free;
    final paid = booking.bookedAt;
    String time(int minutesBefore) {
      final date = paid.subtract(Duration(minutes: minutesBefore));
      return '${date.dateLabel}, ${date.timeLabel}';
    }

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
                  '${booking.customer} bayar 40 detik setelah kode QR '
                  'kedaluwarsa. Uangnya sudah diterima, tapi slotnya sempat '
                  'dilepas.',
                ),
                Timeline([
                  (title: 'Kode QR dibuat', text: time(6), done: true),
                  (
                    title: 'Batas bayar lewat, slot dilepas',
                    text: time(1),
                    done: true,
                  ),
                  (
                    title: 'Uang masuk dari QRIS',
                    text: '${time(0)} · $amount',
                    done: true,
                  ),
                  (title: 'Keputusan tim', text: 'Belum ada', done: false),
                ]),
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
                    'Slotnya sudah dipesan orang lain, jadi cuma bisa refund.',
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
                const InfoRow('ID transaksi', 'QR-2712-5580'),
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

/// Hal penting di atas halaman, dengan satu tombol.
class PanelAlert extends StatelessWidget {
  const PanelAlert(this.title, this.text, {super.key, this.action});

  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.screen,
        vertical: AppSpace.lg,
      ),
      decoration: BoxDecoration(
        color: colors.accentSubtle,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        spacing: AppSpace.md,
        children: [
          AppIcon('warning', color: colors.accentText, size: 20),
          Expanded(child: TwoLines(title, text)),
          ?action,
        ],
      ),
    );
  }
}
