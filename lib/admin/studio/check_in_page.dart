import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../data/api.dart';
import '../../models/dates.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_bookings.dart';
import '../widgets/panel_parts.dart';
import 'studio_actions.dart';

/// Hasil pemeriksaan satu e-ticket. [problem] kosong berarti boleh masuk.
typedef TicketCheck = ({
  PanelBooking? booking,
  String? problem,

  /// Lewat batas telat, tapi studio masih boleh memulai sesinya.
  bool late,
});

/// [code] berupa kode booking, atau isi QR e-ticket dari pemindai USB.
/// Dengan [start] sesinya langsung dimulai.
Future<TicketCheck> checkTicket(
  AdminState admin,
  String code, {
  bool start = false,
  bool force = false,
}) async {
  try {
    final result = await admin.act(
      'POST',
      '/checkin',
      start ? const {'bookings'} : const {},
      {'qr': code.trim(), if (start) 'mulai': true, if (force) 'paksa': true},
    );
    final problem = result['masalah'];
    return (
      booking: PanelBooking.fromJson(result['booking']),
      problem: problem?['pesan'] as String?,
      late: problem?['bisaDipaksa'] == true,
    );
  } on ApiError catch (error) {
    if (start || error.status != 404) rethrow;
    return (
      booking: null,
      problem:
          'Nggak ada booking dengan kode ini di studiomu. Cek lagi kodenya di '
          'e-ticket penyewa.',
      late: false,
    );
  }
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
  String? _code;
  TicketCheck? _result;
  bool _ready = false;
  int _resets = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    final code = _typed.trim();
    if (code.isEmpty || !mounted) return;
    final admin = context.admin;
    await context.attempt(() async {
      final result = await checkTicket(admin, code);
      if (!mounted) return;
      setState(() {
        _code = code;
        _result = result;
        _ready = false;
      });
    });
  }

  Future<void> _start(PanelBooking booking, {bool force = false}) async {
    final admin = context.admin;
    final started = await context.attempt(
      () => checkTicket(admin, _code!, start: true, force: force),
    );
    if (!started || !mounted) return;
    context.toast('Sesi ${booking.customer} dimulai');
    _reset();
  }

  void _reset() => setState(() {
    _typed = '';
    _code = null;
    _result = null;
    _ready = false;
    _resets++;
  });

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    if (admin.day(admin.now())?.sessions.isEmpty ?? true) {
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
    final check = _result;
    return PanelScaffold(
      title: 'Check-in',
      area: PanelArea.checkIn,
      children: [
        TwoColumns(
          sideWidth: 420,
          main: [
            _Camera(
              check,
              onCode: (code) {
                _typed = code;
                _check();
              },
            ),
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
                    'Pindai QR-nya atau ketik kodenya. Pemindai USB juga bisa.',
                    muted: true,
                  ),
                ],
              )
            else if (check.problem == null)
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
          onPressed: _ready ? () => _start(booking) : null,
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
      title: booking == null
          ? 'Kode nggak ketemu'
          : check.late
          ? 'Lewat batas telat'
          : 'Belum bisa check-in',
      trailing: check.late
          ? const StatusDot('Telat', StatusKind.waiting)
          : const StatusDot('Ditolak', StatusKind.failed),
      spacing: AppSpace.md,
      children: [
        PanelText(
          check.late
              ? 'Batas telatnya jam ${booking!.lateLimit.timeLabel}. Kamu bisa '
                    'tetap mulai sesi atau tandai tidak datang.'
              : check.problem!,
        ),
        InfoRow('Kode', booking?.code ?? _code!),
        if (booking != null) InfoRow('Penyewa', booking.customer),
        if (check.late) ...[
          PanelButton(
            'Tetap Mulai Sesi',
            onPressed: () => _start(booking!, force: true),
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

/// Kameranya baru menyala setelah ditekan, karena ada studio yang memakai
/// pemindai USB.
class _Camera extends StatefulWidget {
  const _Camera(this.check, {required this.onCode});

  final TicketCheck? check;
  final ValueChanged<String> onCode;

  @override
  State<_Camera> createState() => _CameraState();
}

class _CameraState extends State<_Camera> {
  bool _on = false;

  void _detect(BarcodeCapture capture) {
    final code = capture.barcodes
        .where((b) => b.format == BarcodeFormat.qrCode)
        .firstOrNull
        ?.rawValue;
    if (code != null) widget.onCode(code);
  }

  @override
  Widget build(BuildContext context) {
    const light = AppColors.alwaysLight;
    final check = widget.check;
    final scanning = _on && check == null;
    Widget text(String text) => Text(
      text,
      textAlign: TextAlign.center,
      style: AppText.table.copyWith(color: light),
    );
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
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              border: Border.all(color: light, width: 3),
              borderRadius: BorderRadius.circular(AppRadius.sheet),
            ),
            child: scanning
                ? MobileScanner(
                    onDetect: _detect,
                    errorBuilder: (_, error) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.lg),
                        child: text(
                          error.errorCode ==
                                  MobileScannerErrorCode.permissionDenied
                              ? 'Izinkan akses kamera di browser, atau ketik '
                                    'kodenya.'
                              : 'Kameranya nggak bisa dipakai. Ketik kodenya '
                                    'aja.',
                        ),
                      ),
                    ),
                  )
                : Center(
                    child: AppIcon(
                      check == null
                          ? 'qr'
                          : check.problem == null
                          ? 'check'
                          : 'close',
                      color: light,
                      size: 64,
                    ),
                  ),
          ),
          if (check != null)
            text(
              check.problem == null
                  ? 'E-ticket terbaca'
                  : 'Terbaca, tapi belum bisa check-in',
            )
          else if (scanning)
            text('Arahkan QR e-ticket ke kamera')
          else
            SizedBox(
              height: 48,
              child: PanelButton(
                'Nyalakan Kamera',
                onPressed: () => setState(() => _on = true),
              ),
            ),
        ],
      ),
    );
  }
}
