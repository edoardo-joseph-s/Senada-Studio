import 'package:material_ui/material_ui.dart';

import '../models/dates.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/overlays.dart';
import 'help_page.dart';
import 'navigation.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late AppState _app;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = context.app;
  }

  /// Baru dianggap dibaca sesudah halamannya ditutup, supaya tandanya sempat
  /// terlihat.
  @override
  void dispose() {
    _app.markNoticesRead().ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final today = app.now().dateOnly;
    final loaded = app.notices;
    // Dimuat dari sekarang, dipakai waktu notifikasinya ditekan.
    app.orders;
    final notices = loaded ?? const <Notice>[];
    return AppPage(
      title: 'Notifikasi',
      padding: const EdgeInsets.only(top: AppSpace.sm, bottom: AppSpace.xl),
      empty: loaded == null
          ? LoadState(app.errorOf('/akun/notifikasi'), onRetry: app.touch)
          : notices.isEmpty
          ? const EmptyState(
              icon: 'bell',
              title: 'Belum ada notifikasi',
              message:
                  'Pengingat jadwal, status pembayaran, dan kabar refund bakal '
                  'muncul di sini.',
            )
          : null,
      children: [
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

  final Notice notice;
  final bool isToday;

  void _open(BuildContext context) {
    final code = notice.orderCode;
    if (code == null) {
      context.push(const HelpPage());
      return;
    }
    final order = context.app.orders?.where((o) => o.code == code).firstOrNull;
    // Pesanannya belum termuat.
    if (order == null) return context.openOrders();
    final refund = order.refund;
    refund != null && (refund.account == null || refund.onHold)
        ? context.openRefund(order)
        : context.openOrder(order);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    final unread = notice.unread;
    return Material(
      color: unread ? colors.surface : colors.background,
      child: InkWell(
        onTap: () => _open(context),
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
                child: AppIcon(
                  notice.orderCode == null ? 'chat' : 'document',
                  color: colors.textPrimary,
                ),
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
