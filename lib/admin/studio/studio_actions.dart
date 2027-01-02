import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../admin_state.dart';
import '../data/panel_bookings.dart';
import '../data/panel_partners.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';

/// Menutup satu room di jam tertentu supaya tidak bisa dipesan.
Future<void> blockHours(
  BuildContext context, {
  PanelRoom? room,
  DateTime? start,
}) async {
  final admin = context.admin;
  final studio = admin.studio;
  final today = admin.now().dateOnly;
  final dates = {
    for (var i = 0; i <= 60; i++) today.addDays(i).shortLabel: today.addDays(i),
  };
  const reasons = [
    'Dipakai di luar aplikasi',
    'Servis atau bersih-bersih',
    'Studio tutup',
  ];
  final first =
      start ?? today.add(Duration(hours: (admin.now().hour + 1).clamp(0, 23)));
  var chosen = (room ?? studio.rooms.first).id!;
  var date = first.shortLabel;
  var from = first.hour;
  var to = (from + 2).clamp(1, 24);
  var reason = reasons.first;
  DateTime at(int hour) => dates[date]!.add(Duration(hours: hour));
  int hour(String label) => int.parse(label.split(':').first);
  StudioDay? day() => admin.day(dates[date]!);
  bool isTaken() =>
      day()!.sessions.any(
        (s) =>
            s.roomId == chosen &&
            s.start.isBefore(at(to)) &&
            s.end.isAfter(at(from)),
      ) ||
      day()!.blocks.any(
        (b) => b.roomId == chosen && b.from < to && b.to > from,
      );
  String? problem() => to <= from
      ? 'Jam selesainya harus setelah jam mulai.'
      : !at(to).isAfter(admin.now())
      ? 'Jam ini sudah lewat.'
      : day() != null && isTaken()
      ? 'Ada booking atau jam tutup di waktu ini. Pilih jam lain.'
      : null;
  final confirmed = await showPanelDialog(
    context,
    title: 'Blokir jam',
    text: 'Jam ini nggak bisa dipesan lewat aplikasi.',
    confirm: 'Blokir',
    canConfirm: () => day() != null && problem() == null,
    children: (dialog, update) => [
      FilterTabs(
        // Lewat dialognya supaya ikut dibangun lagi begitu jadwalnya termuat.
        {for (final room in dialog.admin.studio.rooms) room.id!: room.name},
        selected: chosen,
        onSelected: (value) {
          chosen = value;
          update();
        },
      ),
      PanelSelect(
        'Tanggal',
        dates.keys.toList(),
        selected: date,
        onSelected: (value) {
          date = value;
          update();
        },
      ),
      FieldPair(
        PanelSelect(
          'Dari',
          [for (var h = 0; h < 24; h++) hourLabel(h)],
          selected: hourLabel(from),
          onSelected: (value) {
            from = hour(value);
            update();
          },
        ),
        PanelSelect(
          'Sampai',
          [for (var h = 1; h <= 24; h++) hourLabel(h)],
          selected: hourLabel(to),
          error: problem(),
          onSelected: (value) {
            to = hour(value);
            update();
          },
        ),
      ),
      RadioRows(
        {for (final reason in reasons) reason: (reason, null)},
        label: 'Alasan',
        selected: reason,
        onChanged: (value) {
          reason = value;
          update();
        },
      ),
    ],
  );
  if (!confirmed || !context.mounted) return;
  final blocked = await context.attempt(
    () => admin.act(
      'POST',
      '/blokir',
      const {'slots'},
      {
        'roomId': chosen,
        'tanggal': dateKey(dates[date]!),
        'dari': from,
        'sampai': to,
        'alasan': reason,
      },
    ),
  );
  if (blocked && context.mounted) {
    context.toast('Jam ${hourLabel(from)}–${hourLabel(to)} diblokir');
  }
}

Future<void> reopenHours(
  BuildContext context,
  RoomBlock block,
  DateTime date,
) async {
  final admin = context.admin;
  final room = admin.studio.room(block.roomId)?.name ?? 'Room ini';
  final hours = hoursText((block.from, block.to));
  final confirmed = await showPanelDialog(
    context,
    title: 'Buka lagi jam ini?',
    text: '$room jam $hours bisa dipesan lagi di aplikasi.',
    confirm: 'Buka',
    cancel: 'Biarkan Tutup',
    width: 440,
  );
  if (!confirmed || !context.mounted) return;
  final opened = await context.attempt(
    () => admin.act(
      'POST',
      '/buka-blokir',
      const {'slots'},
      {
        'roomId': block.roomId,
        'tanggal': dateKey(date),
        'dari': block.from,
        'sampai': block.to,
      },
    ),
  );
  if (opened && context.mounted) context.toast('Jam sudah dibuka lagi');
}

/// Tindakan untuk satu booking, mis. `selesai`. [done] muncul kalau berhasil.
Future<bool> _bookingAction(
  BuildContext context,
  PanelBooking booking,
  String action,
  String done, [
  String? reason,
]) async {
  final admin = context.admin;
  final ok = await context.attempt(
    () => admin.act(
      'POST',
      '/bookings/${booking.code}/$action',
      const {'bookings', 'slots'},
      {'alasan': ?reason},
    ),
  );
  if (ok && context.mounted) context.toast(done);
  return ok;
}

Future<void> finishSession(BuildContext context, PanelBooking booking) =>
    _bookingAction(
      context,
      booking,
      'selesai',
      'Sesi selesai, room siap dipakai lagi',
    );

/// Mengembalikan `true` kalau jadi ditandai.
Future<bool> markNoShow(BuildContext context, PanelBooking booking) async {
  final confirmed = await showPanelDialog(
    context,
    title: 'Tandai tidak datang?',
    text:
        'Bisa dilakukan setelah batas telat. Slot dilepas dan sewa tetap '
        'dibayar ke studio. Penyewa dapat notifikasi dan nggak dapat refund.',
    confirm: 'Tandai',
    children: (_, _) => [
      InfoRow('Penyewa', booking.customer),
      InfoRow(
        'Batas telat',
        '${booking.lateLimit.dayMonth}, ${booking.lateLimit.timeLabel}',
      ),
    ],
  );
  if (!confirmed || !context.mounted) return false;
  return _bookingAction(
    context,
    booking,
    'tidak-datang',
    'Penyewa ditandai tidak datang',
  );
}

/// Pembatalan dari studio selalu refund penuh.
Future<void> cancelByStudio(BuildContext context, PanelBooking booking) async {
  const reasons = [
    'Alat atau listrik bermasalah',
    'Jadwal bentrok',
    'Studio tutup mendadak',
  ];
  var reason = reasons.first;
  final confirmed = await showPanelDialog(
    context,
    title: 'Batalkan karena studio nggak bisa?',
    text:
        'Penyewa dapat refund penuh, termasuk biaya layanan dan aplikasi. '
        'Kamu nggak dapat bayaran sesi ini.',
    confirm: 'Batalkan Booking',
    cancel: 'Nggak Jadi',
    children: (_, update) => [
      InfoRow('Penyewa', booking.customer),
      RadioRows(
        {for (final reason in reasons) reason: (reason, null)},
        label: 'Alasan',
        selected: reason,
        onChanged: (value) {
          reason = value;
          update();
        },
      ),
    ],
  );
  if (!confirmed || !context.mounted) return;
  await _bookingAction(
    context,
    booking,
    'batal',
    'Booking dibatalkan, refund masuk antrean',
    reason,
  );
}

Future<void> undoNoShow(BuildContext context, PanelBooking booking) async {
  const played = 'Penyewa sudah main, lupa di-check-in';
  const roomTaken = 'Penyewa datang, tapi room sudah dipakai orang';
  var reason = played;
  final confirmed = await showPanelDialog(
    context,
    title: 'Batalkan tanda tidak datang?',
    text:
        'Cek dulu catatan sesinya. Status booking langsung berubah dan '
        'penyewa dapat notifikasi.',
    confirm: 'Batalkan Tanda',
    cancel: 'Nggak Jadi',
    children: (_, update) => [
      InfoRow('Penyewa', booking.customer),
      RadioRows(
        const {
          played: (played, null),
          roomTaken: (
            roomTaken,
            'Refund penuh, termasuk biaya layanan dan aplikasi. Kamu nggak '
                'dapat bayaran.',
          ),
        },
        label: 'Alasan',
        selected: reason,
        onChanged: (value) {
          reason = value;
          update();
        },
      ),
    ],
  );
  if (!confirmed || !context.mounted) return;
  final cancelled = reason == roomTaken;
  await _bookingAction(
    context,
    booking,
    'batal-tanda',
    cancelled
        ? 'Booking dibatalkan, refund masuk antrean'
        : 'Tanda dibatalkan, penyewa sudah dikabari',
    cancelled ? 'room_dipakai' : 'sudah_main',
  );
}

/// Booking berikutnya yang belum datang.
class NextArrivals extends StatelessWidget {
  const NextArrivals({super.key});

  @override
  Widget build(BuildContext context) {
    final next = context.admin.arrivalsToday.take(3).toList();
    return PanelCard(
      title: 'Datang berikutnya',
      spacing: AppSpace.md,
      children: [
        if (next.isEmpty)
          const PanelText('Nggak ada lagi yang datang hari ini.', muted: true),
        for (final booking in next)
          Row(
            spacing: AppSpace.lg,
            children: [
              PanelText(
                '${booking.start.timeLabel} · ${booking.room}',
                muted: true,
              ),
              Expanded(
                child: PanelText(
                  booking.customer,
                  strong: true,
                  align: TextAlign.end,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
