import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_bookings.dart';
import '../widgets/panel_parts.dart';
import 'studio_actions.dart';

/// Hasil pemeriksaan satu e-ticket. [title] kosong berarti boleh masuk.
typedef TicketCheck = ({
  PanelBooking? booking,
  String? title,
  String text,
  bool late,
});

/// Check-in dibuka 30 menit sebelum sesi.
const _early = Duration(minutes: 30);

TicketCheck checkTicket(AdminState admin, String code) {
  final booking = admin.booking(code.trim().toUpperCase());
  final now = admin.now();
  TicketCheck rejected(String title, String text, {bool late = false}) =>
      (booking: booking, title: title, text: text, late: late);

  if (booking == null || booking.studio.slug != admin.studio.slug) {
    return (
      booking: null,
      title: 'Kode nggak ketemu',
      text:
          'Nggak ada booking dengan kode ini di studiomu. Cek lagi kodenya di '
          'e-ticket penyewa.',
      late: false,
    );
  }
  final start = booking.start;
  return switch (booking.status) {
    OrderStatus.unpaid ||
    OrderStatus.checking ||
    OrderStatus.expired => rejected(
      'Belum dibayar',
      'Pembayarannya belum masuk. Minta penyewa menyelesaikannya di aplikasi.',
    ),
    OrderStatus.cancelled => rejected(
      'Booking dibatalkan',
      'Slotnya sudah dilepas, jadi e-ticket ini nggak berlaku lagi.',
    ),
    OrderStatus.noShow => rejected(
      'Ditandai tidak datang',
      'Slotnya sudah dilepas karena lewat batas telat.',
    ),
    _ when booking.checkedInAt != null => rejected(
      'E-ticket sudah dipakai',
      'Dipakai check-in ${booking.checkedInAt!.dayMonth}, jam '
          '${booking.checkedInAt!.timeLabel}.',
    ),
    _ when start.dateOnly != now.dateOnly => rejected(
      'Bukan jadwal hari ini',
      'E-ticket ini untuk ${start.longLabel} jam ${start.timeLabel}. Minta '
          'penyewa cek lagi jadwalnya.',
    ),
    _ when now.isBefore(start.subtract(_early)) => rejected(
      'Belum waktunya check-in',
      'Check-in dibuka jam ${start.subtract(_early).timeLabel}, 30 menit '
          'sebelum sesi.',
    ),
    _ when now.isAfter(booking.lateLimit) => rejected(
      'Lewat batas telat',
      'Batas telatnya jam ${booking.lateLimit.timeLabel}. Kamu bisa tetap '
          'mulai sesi atau tandai tidak datang.',
      late: true,
    ),
    _ => (booking: booking, title: null, text: '', late: false),
  };
}

class CheckInPage extends StatefulWidget {
  const CheckInPage({super.key, this.code});

  /// Kode yang langsung diperiksa, mis. dari Detail Booking.
  final String? code;

  @override
  State<CheckInPage> createState() => _CheckInPageState();
}

class _CheckInPageState extends State<CheckInPage> {
  late String _typed = widget.code ?? '';
  late String? _code = widget.code;
  bool _ready = false;
  int _resets = 0;

  void _check() {
    if (_typed.trim().isEmpty) return;
    setState(() {
      _code = _typed;
      _ready = false;
    });
  }

  void _reset() => setState(() {
    _typed = '';
    _code = null;
    _ready = false;
    _resets++;
  });

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    if (admin.studioSessions(admin.now()).isEmpty) {
      return PanelScaffold(
        title: 'Check-in',
        area: PanelArea.checkIn,
        children: [
          EmptyPanel(
            icon: 'scan',
            title: 'Belum ada yang bisa check-in',
            text: 'E-ticket baru bisa dipindai setelah ada booking hari ini.',
            actions: [
              PanelButton.outline(
                'Lihat Jadwal',
                onPressed: () => context.goTo('/jadwal'),
              ),
            ],
          ),
        ],
      );
    }
    final code = _code;
    final check = code == null ? null : checkTicket(admin, code);
    return PanelScaffold(
      title: 'Check-in',
      area: PanelArea.checkIn,
      children: [
        TwoColumns(
          sideWidth: 420,
          main: [
            _Camera(check),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: AppSpace.md,
              children: [
                Expanded(
                  child: PanelField(
                    'Atau ketik kode booking',
                    key: ValueKey(_resets),
                    text: _typed,
                    hint: 'SND-2712-084',
                    onChanged: (text) => _typed = text,
                    // Pemindai USB mengetik kodenya lalu menekan Enter.
                    onSubmitted: _check,
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: PanelButton.outline('Cek', onPressed: _check),
                ),
              ],
            ),
          ],
          side: [
            if (check == null)
              const PanelCard(
                title: 'Belum ada yang dipindai',
                children: [
                  PanelText(
                    'Hasilnya muncul di sini. Pemindai USB bisa dipakai.',
                    muted: true,
                  ),
                ],
              )
            else if (check.title == null)
              _accepted(check.booking!)
            else
              _rejected(check),
            const NextArrivals(),
          ],
        ),
      ],
    );
  }

  Widget _accepted(PanelBooking booking) {
    final now = context.admin.now();
    final early = booking.start.difference(now).inMinutes;
    return PanelCard(
      title: booking.customer,
      trailing: const StatusDot('E-ticket cocok', StatusKind.success),
      spacing: AppSpace.md,
      children: [
        InfoRow('Kode', booking.code),
        InfoRow('Ruangan', booking.roomLabel),
        InfoRow('Jadwal', booking.timeRange),
        InfoRow(
          'Datang',
          '${now.timeLabel}, '
              '${early > 0
                  ? 'lebih awal $early menit'
                  : early < 0
                  ? 'telat ${-early} menit'
                  : 'tepat waktu'}',
        ),
        if (booking.note.isNotEmpty) InfoRow('Catatan penyewa', booking.note),
        const Divider(),
        CheckRow(
          '${booking.room} sudah siap dipakai',
          value: _ready,
          onChanged: (ready) => setState(() => _ready = ready),
        ),
        PanelButton(
          'Mulai Sesi',
          onPressed: _ready
              ? () {
                  startSession(context, booking);
                  _reset();
                }
              : null,
        ),
        PanelButton(
          'Pindai Lagi',
          style: AppButtonStyle.text,
          onPressed: _reset,
        ),
      ],
    );
  }

  Widget _rejected(TicketCheck check) {
    final booking = check.booking;
    return PanelCard(
      title: check.title!,
      trailing: check.late
          ? const StatusDot('Telat', StatusKind.waiting)
          : const StatusDot('Ditolak', StatusKind.failed),
      spacing: AppSpace.md,
      children: [
        PanelText(check.text),
        InfoRow('Kode', booking?.code ?? _code!.trim()),
        if (booking != null) InfoRow('Penyewa', booking.customer),
        if (check.late) ...[
          PanelButton(
            'Tetap Mulai Sesi',
            onPressed: () {
              startSession(context, booking!);
              _reset();
            },
          ),
          PanelButton.outline(
            'Tandai Tidak Datang',
            onPressed: () async {
              if (await markNoShow(context, booking!) && mounted) _reset();
            },
          ),
          PanelButton(
            'Pindai Lagi',
            style: AppButtonStyle.text,
            onPressed: _reset,
          ),
        ] else
          PanelButton('Pindai Lagi', onPressed: _reset),
      ],
    );
  }
}

/// shortcut: kamera belum membaca QR karena butuh paket tambahan. Pasang
/// pemindai QR web kalau studio tidak memakai pemindai USB.
class _Camera extends StatelessWidget {
  const _Camera(this.check);

  final TicketCheck? check;

  @override
  Widget build(BuildContext context) {
    const light = AppColors.alwaysLight;
    return Container(
      height: 460,
      decoration: BoxDecoration(
        color: AppColors.alwaysDark,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpace.screen,
        children: [
          Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              border: Border.all(color: light, width: 3),
              borderRadius: BorderRadius.circular(AppRadius.sheet),
            ),
            child: Center(
              child: AppIcon(
                check == null
                    ? 'qr'
                    : check!.title == null
                    ? 'check'
                    : 'close',
                color: light,
                size: 64,
              ),
            ),
          ),
          Text(
            check == null
                ? 'Kamera belum aktif. Ketik kodenya atau pakai pemindai USB.'
                : check!.title == null
                ? 'E-ticket terbaca'
                : 'Terbaca, tapi belum bisa check-in',
            textAlign: TextAlign.center,
            style: AppText.table.copyWith(color: light),
          ),
        ],
      ),
    );
  }
}
