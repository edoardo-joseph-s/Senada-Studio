import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../admin_state.dart';
import '../data/panel_bookings.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';

/// Menutup satu room di jam tertentu supaya tidak bisa dipesan.
Future<void> blockHours(
  BuildContext context, {
  String? room,
  DateTime? start,
}) async {
  final admin = context.admin;
  final studio = admin.studio;
  final today = admin.now().dateOnly;
  final dates = {
    for (var i = 0; i <= 2 * maxDaysAhead; i++)
      today.addDays(i).shortLabel: today.addDays(i),
  };
  const reasons = [
    'Dipakai di luar aplikasi',
    'Servis atau bersih-bersih',
    'Studio tutup',
  ];
  final first =
      start ??
      today.add(
        Duration(hours: (admin.now().hour + 1).clamp(openHour, closeHour - 1)),
      );
  var chosen = room ?? studio.rooms.first.name;
  var date = first.shortLabel;
  var from = first.hour;
  var to = (from + sessionHours).clamp(openHour, closeHour);
  var reason = reasons.first;
  DateTime at(int hour) => dates[date]!.add(Duration(hours: hour));
  String label(int hour) => '$hour:00';
  int hour(String label) => int.parse(label.split(':').first);
  String? problem() => to <= from
      ? 'Jam selesainya harus setelah jam mulai.'
      : !at(to).isAfter(admin.now())
      ? 'Jam ini sudah lewat.'
      : admin.isTaken(studio.slug, chosen, at(from), at(to))
      ? 'Ada booking atau jam tutup di waktu ini. Pilih jam lain.'
      : null;
  final confirmed = await showPanelDialog(
    context,
    title: 'Blokir jam',
    text: 'Jam ini nggak bisa dipesan lewat aplikasi.',
    confirm: 'Blokir',
    canConfirm: () => problem() == null,
    children: (_, update) => [
      FilterTabs(
        {for (final room in studio.rooms) room.name: room.name},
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
          [for (var h = openHour; h < closeHour; h++) label(h)],
          selected: label(from),
          onSelected: (value) {
            from = hour(value);
            update();
          },
        ),
        PanelSelect(
          'Sampai',
          [for (var h = openHour + 1; h <= closeHour; h++) label(h)],
          selected: label(to),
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
  final block = RoomBlock(studio.slug, chosen, at(from), at(to), reason);
  admin.change(() => admin.blocks.add(block));
  context.toast('Jam ${block.hours} diblokir');
}

Future<void> reopenHours(BuildContext context, RoomBlock block) async {
  final admin = context.admin;
  final confirmed = await showPanelDialog(
    context,
    title: 'Buka lagi jam ini?',
    text: '${block.room} jam ${block.hours} bisa dipesan lagi di aplikasi.',
    confirm: 'Buka',
    cancel: 'Biarkan Tutup',
    width: 440,
  );
  if (!confirmed || !context.mounted) return;
  admin.change(() => admin.blocks.remove(block));
  context.toast('Jam sudah dibuka lagi');
}

void startSession(BuildContext context, PanelBooking booking) {
  final admin = context.admin;
  admin.change(() => booking.checkedInAt = admin.now());
  context.toast('Sesi ${booking.customer} dimulai');
}

void finishSession(BuildContext context, PanelBooking booking) {
  context.admin.change(() => booking.status = OrderStatus.done);
  context.toast('Sesi selesai, room siap dipakai lagi');
}

/// Mengembalikan `true` kalau jadi ditandai.
Future<bool> markNoShow(BuildContext context, PanelBooking booking) async {
  final admin = context.admin;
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
  admin.change(
    () => booking
      ..status = OrderStatus.noShow
      ..noShowAt = admin.now(),
  );
  context.toast('Penyewa ditandai tidak datang');
  return true;
}

/// Pembatalan dari studio selalu refund penuh.
Future<void> cancelByStudio(BuildContext context, PanelBooking booking) async {
  final admin = context.admin;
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
      InfoRow('Refund ke penyewa', rupiah(booking.pricing.total)),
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
  admin.cancelBooking(booking, reason: reason, refund: booking.pricing.total);
  context.toast('Booking dibatalkan, refund masuk antrean');
}

Future<void> undoNoShow(BuildContext context, PanelBooking booking) async {
  final admin = context.admin;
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
  if (reason == roomTaken) {
    admin.cancelBooking(booking, reason: reason, refund: booking.pricing.total);
    context.toast('Booking dibatalkan, refund masuk antrean');
    return;
  }
  admin.change(
    () => booking
      ..status = OrderStatus.done
      ..checkedInAt = booking.start,
  );
  context.toast('Tanda dibatalkan, penyewa sudah dikabari');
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
