import 'package:material_ui/material_ui.dart';

import '../models/dates.dart';
import '../models/order.dart';
import '../models/studio.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_page.dart';
import '../widgets/order_parts.dart';
import '../widgets/overlays.dart';
import '../widgets/review_card.dart';
import 'navigation.dart';
import 'order_detail_page.dart';

/// Isi tab Pesanan.
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final orders = _orders(app);
    return AppPage(
      title: 'Pesanan Saya',
      showBack: false,
      headerLine: true,
      padding: AppPage.listPadding,
      empty: !app.signedIn
          ? EmptyState(
              icon: 'profile',
              title: 'Kamu belum masuk',
              message: 'Masuk buat lihat pesanan dan e-ticket kamu.',
              action: 'Masuk',
              onAction: context.signIn,
            )
          : orders == null
          ? LoadState(app.ordersError, onRetry: app.touch)
          : orders.isEmpty
          ? EmptyState(
              icon: app.showHistory ? 'clock' : 'calendar',
              title: app.showHistory
                  ? 'Belum ada riwayat'
                  : 'Belum ada pesanan',
              message: app.showHistory
                  ? 'Sesi yang sudah selesai bakal muncul di sini.'
                  : 'Booking studio kamu bakal muncul di sini.',
              action: 'Cari Studio',
              onAction: context.goHome,
            )
          : null,
      children: [
        if (app.signedIn) ...[
          _Tabs(history: app.showHistory),
          ..._sections(context, app, orders ?? const []),
        ],
      ],
    );
  }

  List<Order>? _orders(AppState app) {
    final all = app.orders;
    if (all == null) return null;
    bool isOngoing(Order order) => const {
      OrderStatus.unpaid,
      OrderStatus.checking,
      OrderStatus.active,
      OrderStatus.playing,
    }.contains(order.status);
    return [
      for (final order in all)
        if (isOngoing(order) != app.showHistory) order,
    ]..sort((a, b) => a.start.compareTo(b.start));
  }

  List<Widget> _sections(
    BuildContext context,
    AppState app,
    List<Order> orders,
  ) {
    final groups = <String, List<Order>>{};
    for (final order in app.showHistory ? orders.reversed : orders) {
      final title = app.showHistory
          ? order.start.monthLongLabel
          : order.isPaid
          ? 'Jadwal Aktif'
          : 'Menunggu Pembayaran';
      (groups[title] ??= []).add(order);
    }
    return [
      // Tagihan selalu di atas jadwal yang sudah aktif.
      for (final MapEntry(key: title, value: orders) in [
        ...groups.entries.where((g) => g.key == 'Menunggu Pembayaran'),
        ...groups.entries.where((g) => g.key != 'Menunggu Pembayaran'),
      ])
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            Text(
              title,
              style: AppText.subtitle.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
            for (final order in orders) _OrderCard(order),
          ],
        ),
    ];
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.history});

  final bool history;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpace.xs),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        children: [
          for (final (label, value) in const [
            ('Berlangsung', false),
            ('Riwayat', true),
          ])
            Expanded(
              child: Semantics(
                button: true,
                selected: value == history,
                child: Material(
                  color: value == history ? colors.accent : Colors.transparent,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => context.app.openOrders(history: value),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.sm),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppText.label.copyWith(
                          color: value == history
                              ? colors.background
                              : colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard(this.order);

  final Order order;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final unpaid = order.status == OrderStatus.unpaid;
    return AppCard(
      lineColor: unpaid ? colors.borderStrong : null,
      onTap: () => context.push(OrderDetailPage(order)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              if (unpaid)
                CountdownRow(order.payBefore, label: 'Sisa waktu')
              else
                Text(
                  order.code,
                  style: AppText.caption.copyWith(color: colors.textSecondary),
                ),
              StatusPill.order(context, order.status),
            ],
          ),
          SessionInfo(order),
          const Divider(),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              Text(
                rupiah(order.pricing.total),
                style: AppText.subtitle.copyWith(color: colors.accent),
              ),
              OrderActionButton(order, inList: true),
            ],
          ),
        ],
      ),
    );
  }
}

/// Foto, nama studio, jadwal, dan ruangan.
class SessionInfo extends StatelessWidget {
  const SessionInfo(
    this.order, {
    super.key,
    this.showHours = false,
    this.spacing = AppSpace.xxs,
  });

  final Order order;
  final bool showHours;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return Row(
      spacing: AppSpace.md,
      children: [
        PhotoThumb(order.studio.photo),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: spacing,
            children: [
              Text(
                order.studio.name,
                style: AppText.label.copyWith(color: colors.textPrimary),
              ),
              Text(order.scheduleLabel, style: caption),
              Text(
                '${order.roomLabel}${showHours ? ' (${order.pricing.hours} jam)' : ''}',
                style: caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tombol utama pesanan, mengikuti statusnya.
class OrderActionButton extends StatelessWidget {
  const OrderActionButton(this.order, {super.key, this.inList = false});

  final Order order;

  /// Di daftar, memesan ulang memakai tombol bergaris, dan pengisian rekening
  /// dibuka lewat detail.
  final bool inList;

  @override
  Widget build(BuildContext context) {
    final needsAccount =
        order.refund != null &&
        (order.refund!.account == null || order.refund!.onHold);
    return switch (order.status) {
      OrderStatus.unpaid => AppButton(
        'Bayar QRIS',
        onPressed: () => context.openPayment(order),
      ),
      OrderStatus.checking => AppButton(
        'Cek Status',
        onPressed: () => context.openPayment(order),
      ),
      OrderStatus.active || OrderStatus.playing => AppButton(
        'Lihat E-Ticket',
        icon: 'qr',
        padding: inList ? AppSpace.lg : AppSpace.sm,
        onPressed: () => context.openTicket(order),
      ),
      OrderStatus.done when !order.reviewed => AppButton(
        'Tulis Ulasan',
        onPressed: () => context.writeReview(order),
      ),
      OrderStatus.cancelled when needsAccount && !inList => AppButton(
        'Isi Rekening',
        padding: AppSpace.sm,
        onPressed: () => context.openRefund(order),
      ),
      _ => AppButton(
        order.status == OrderStatus.expired ? 'Pesan Ulang' : 'Pesan Lagi',
        style: inList ? AppButtonStyle.outline : AppButtonStyle.primary,
        onPressed: () => context.bookStudio(order.studio),
      ),
    };
  }
}
