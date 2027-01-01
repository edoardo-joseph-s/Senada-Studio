import 'package:material_ui/material_ui.dart';

import '../data/sample_studios.dart';
import '../models/dates.dart';
import '../models/order.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/overlays.dart';
import 'navigation.dart';

typedef _Notice = ({
  String icon,
  String title,
  String text,
  DateTime at,
  bool isNew,
  VoidCallback onTap,
});

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  /// shortcut: daftar contoh dari design, belum bertambah waktu ada kejadian
  /// baru. Ganti dengan notifikasi dari server.
  List<_Notice> _notices(BuildContext context) {
    final orders = context.app.orders;
    void open(String code, [void Function(Order)? action]) {
      final order = orders.where((o) => o.code == code).firstOrNull;
      if (order != null) (action ?? context.openOrder)(order);
    }

    return [
      (
        icon: 'bell',
        title: 'Booking kamu 3 hari lagi',
        text:
            'Senada Studio Kemang, Rabu 30 Des jam 19:00. Jadwal bisa diubah '
            'sampai 29 Des.',
        at: DateTime(2026, 12, 27, 8),
        isNew: true,
        onTap: () => open('SND-3012-112'),
      ),
      (
        icon: 'document',
        title: 'Syarat & Ketentuan diperbarui',
        text:
            'Ada perubahan biaya layanan dan aturan booking. Berlaku mulai '
            '4 Januari 2027.',
        at: DateTime(2026, 12, 27, 7),
        isNew: false,
        onTap: context.openTerms,
      ),
      (
        icon: 'document',
        title: 'Jadwal diubah tim Senada',
        text:
            'Sesuai permintaanmu, booking di Senada Studio Kemang pindah ke '
            'Rabu, 30 Des jam 19:00.',
        at: DateTime(2026, 12, 26),
        isNew: false,
        onTap: () => open('SND-3012-112'),
      ),
      (
        icon: 'document',
        title: 'Booking dibatalkan studio',
        text:
            'Irama Space nggak bisa dipakai 28 Des. Isi rekening biar '
            'Rp295.600 kembali.',
        at: DateTime(2026, 12, 26),
        isNew: false,
        onTap: () => open(
          'SND-2812-044',
          (order) => order.refund?.account == null
              ? context.openRefund(order)
              : context.openOrder(order),
        ),
      ),
      (
        icon: 'document',
        title: 'Pembayaran berhasil',
        text:
            'Booking SND-3012-112 di Senada Studio Kemang sudah dikonfirmasi.',
        at: DateTime(2026, 12, 25),
        isNew: false,
        onTap: () => open('SND-3012-112'),
      ),
      (
        icon: 'document',
        title: 'Libur Natal, tetap latihan',
        text: 'Akustika Space buka 25 Desember. Pencet buat lihat studionya.',
        at: DateTime(2026, 12, 24),
        isNew: false,
        onTap: () => context.openStudio(SampleStudios.akustika),
      ),
      (
        icon: 'star_outline',
        title: 'Gimana sesi kamu?',
        text: 'Kasih ulasan buat sesi kamu di Akustika Space Kemanggisan.',
        at: DateTime(2026, 12, 21),
        isNew: false,
        onTap: () => open(
          'SND-2012-041',
          (order) => order.review == null
              ? context.writeReview(order)
              : context.openOrder(order),
        ),
      ),
      (
        icon: 'document',
        title: 'Kamu ditandai tidak datang',
        text:
            'Booking SND-0612-022 lewat batas telat 15 menit, jadi nggak ada '
            'refund.',
        at: DateTime(2026, 12, 6),
        isNew: false,
        onTap: () => open('SND-0612-022'),
      ),
      (
        icon: 'clock',
        title: 'Refund sudah masuk',
        text: 'Rp333.000 dari booking 28 Nov sudah balik ke rekening kamu.',
        at: DateTime(2026, 12, 3),
        isNew: false,
        onTap: () => open('SND-2811-063'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final today = app.now().dateOnly;
    final notices = app.signedIn ? _notices(context) : const <_Notice>[];
    return AppPage(
      title: 'Notifikasi',
      padding: const EdgeInsets.only(top: AppSpace.sm, bottom: AppSpace.xl),
      children: [
        if (notices.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpace.screen),
            child: EmptyState(
              icon: 'bell',
              title: 'Belum ada notifikasi',
              message:
                  'Pengingat jadwal, status pembayaran, dan kabar refund bakal '
                  'muncul di sini.',
            ),
          ),
        for (final (title, items) in [
          ('Hari Ini', notices.where((n) => n.at.dateOnly == today)),
          ('Sebelumnya', notices.where((n) => n.at.dateOnly != today)),
        ])
          if (items.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.sm,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.screen,
                  ),
                  child: Text(
                    title,
                    style: AppText.subtitle.copyWith(
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
                Column(
                  children: [
                    for (final (index, notice) in items.indexed) ...[
                      if (index > 0) const Divider(),
                      _NoticeRow(notice, isToday: notice.at.dateOnly == today),
                    ],
                  ],
                ),
              ],
            ),
      ],
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow(this.notice, {required this.isToday});

  final _Notice notice;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    final unread =
        notice.isNew && !context.app.readNotifications.contains(notice.title);
    return Material(
      color: unread ? colors.surface : colors.background,
      child: InkWell(
        onTap: () {
          context.app.markRead(notice.title);
          notice.onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.screen,
            vertical: AppSpace.lg,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.md,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: unread ? colors.background : colors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.border),
                ),
                child: AppIcon(notice.icon, color: colors.textPrimary),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.xs,
                  children: [
                    Row(
                      spacing: AppSpace.sm,
                      children: [
                        Expanded(
                          child: Text(
                            notice.title,
                            style: AppText.label.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          isToday ? notice.at.timeLabel : notice.at.dayMonth,
                          style: caption,
                        ),
                        if (unread)
                          Semantics(
                            label: 'Belum dibaca',
                            child: CircleAvatar(
                              radius: 4,
                              backgroundColor: colors.accent,
                            ),
                          ),
                      ],
                    ),
                    Text(notice.text, style: caption),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
