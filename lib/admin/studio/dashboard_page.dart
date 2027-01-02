import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_bookings.dart';
import '../widgets/booking_parts.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';
import 'studio_actions.dart';

/// Ringkasan hari ini untuk satu studio.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final studio = admin.studio;
    final now = admin.now();
    final today = admin.day(now)?.sessions ?? const <PanelBooking>[];
    final (open, close) = studio.hoursOn(now);
    final done = today.where((b) => b.status == OrderStatus.done).length;
    final playing = today.where((b) => b.isPlaying).length;
    final next = admin.arrivalsToday.firstOrNull;
    // Jadwal tidak memuat uang, jadi sewanya dari daftar booking.
    final rent = [
      for (final b in admin.bookingsIn(now))
        if (b.start.dateOnly == now.dateOnly &&
            b.status != OrderStatus.cancelled)
          b.rent,
    ].fold(0, (sum, rent) => sum + rent);
    final seesMoney = admin.access(PanelArea.booking) != PanelAccess.none;
    final service = admin.gearInService.firstOrNull;
    final review = admin.unanswered.firstOrNull;
    final tasks = [
      if (service case (final room, final gear)?
          when admin.access(PanelArea.tools) != PanelAccess.none)
        TaskRow(
          icon: 'tool',
          title: '${admin.gearInService.length} alat perlu diservis',
          text: '${gear.name}, ${room.name}',
          onTap: () =>
              context.goTo('/alat?room=${Uri.encodeQueryComponent(room.name)}'),
        ),
      if (review != null &&
          admin.access(PanelArea.studioProfile) != PanelAccess.none)
        TaskRow(
          icon: 'star_outline',
          title: '${admin.unanswered.length} ulasan belum dibalas',
          text: 'Bintang ${review.stars} dari ${review.author}',
          onTap: () => context.goTo('/ulasan'),
        ),
    ];
    final wait = next?.start.difference(now).inMinutes ?? 0;
    return PanelScaffold(
      title: 'Ringkasan',
      children: [
        ToolRow(
          start: [
            PanelText('${now.longLabel} · ${now.timeLabel}', muted: true),
          ],
          end: [
            if (studio.rooms.isNotEmpty)
              PanelButton.outline(
                'Blokir Jam',
                onPressed: context.ifCanEdit(
                  PanelArea.schedule,
                  () => blockHours(context),
                ),
              ),
            PanelButton(
              'Pindai Check-in',
              onPressed: context.ifCanEdit(
                PanelArea.checkIn,
                () => context.goTo('/check-in'),
              ),
            ),
          ],
        ),
        StatCards([
          (
            'Sesi hari ini',
            '${today.length}',
            '$done selesai, $playing sedang main',
          ),
          (
            'Jam terisi',
            '${today.fold(0, (sum, b) => sum + b.hours)} dari '
                '${studio.rooms.length * (close - open)}',
            'Dari ${studio.rooms.length} room',
          ),
          if (seesMoney) ('Sewa hari ini', rupiah(rent), 'Sebelum komisi'),
          (
            'Rating',
            studio.reviewCount == 0
                ? '—'
                : '${studio.rating}'.replaceAll('.', ','),
            '${studio.reviewCount} ulasan',
          ),
        ]),
        TwoColumns(
          main: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                PanelHeading(
                  'Jadwal hari ini',
                  trailing: PanelLink(
                    'Buka jadwal',
                    onTap: () => context.goTo('/jadwal'),
                  ),
                ),
                if (today.isEmpty)
                  const EmptyPanel(
                    icon: 'calendar',
                    title: 'Belum ada sesi hari ini',
                    text: 'Sesi yang dipesan lewat aplikasi muncul di sini.',
                  )
                else
                  PanelTable(
                    pageSize: 20,
                    columns: const [
                      PanelColumn('Mulai', width: 60),
                      PanelColumn('Penyewa'),
                      PanelColumn('Ruangan', width: 130),
                      PanelColumn('Status', width: 140),
                    ],
                    rows: [
                      for (final booking in today)
                        PanelRow(
                          [
                            PanelText(booking.start.timeLabel, strong: true),
                            TwoLines(booking.customer, booking.code),
                            booking.shortRoom,
                            StatusDot(
                              booking.sessionLabel,
                              booking.sessionKind,
                            ),
                          ],
                          onTap: seesMoney
                              ? () => context.open('/booking/${booking.code}')
                              : null,
                        ),
                    ],
                  ),
              ],
            ),
          ],
          side: [
            if (next != null)
              PanelCard(
                title: 'Datang berikutnya',
                trailing: Text(
                  wait < 0
                      ? 'Telat ${-wait} menit'
                      : wait < 60
                      ? '$wait menit lagi'
                      : '${wait ~/ 60} jam lagi',
                  style: AppText.tableStrong.copyWith(
                    color: context.colors.accentText,
                  ),
                ),
                spacing: AppSpace.md,
                children: [
                  TwoLines(next.customer, next.roomLabel),
                  InfoRow('Jadwal', next.timeRange),
                  InfoRow('Kode', next.code),
                  InfoRow('Batas telat', next.lateLimit.timeLabel),
                  PanelButton(
                    'Check-in',
                    onPressed: context.ifCanEdit(
                      PanelArea.checkIn,
                      () => context.goTo('/check-in/${next.code}'),
                    ),
                  ),
                ],
              )
            else
              const NextArrivals(),
            if (tasks.isNotEmpty)
              PanelCard(
                title: 'Perlu ditangani',
                spacing: AppSpace.sm,
                children: tasks,
              ),
          ],
        ),
      ],
    );
  }
}
