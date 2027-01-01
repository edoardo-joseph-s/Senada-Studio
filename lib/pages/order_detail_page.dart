import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/dates.dart';
import '../models/order.dart';
import '../models/studio.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/menu_row.dart';
import '../widgets/order_parts.dart';
import '../widgets/overlays.dart';
import 'cancel_page.dart';
import 'map_page.dart';
import 'navigation.dart';
import 'orders_page.dart';
import 'reschedule_page.dart';

class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage(this.order, {super.key});

  final Order order;

  Future<void> _cancelUnpaid(BuildContext context) async {
    final confirmed = await showAppDialog(
      context,
      title: 'Batalkan booking?',
      message:
          'Slot kamu bakal dilepas. Kamu belum bayar, jadi nggak ada biaya.',
      cancel: 'Nggak Jadi',
      confirm: 'Ya, Batalkan',
    );
    // Waktunya bisa habis selama dialog terbuka.
    if (!confirmed || !context.mounted || order.status != OrderStatus.unpaid) {
      return;
    }
    context.app.cancelOrder(order);
    context.openOrders(
      history: true,
      message: 'Booking dibatalkan',
      icon: 'check',
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final policy = _policy(context);
    return AppPage(
      title: 'Detail Pesanan',
      spacing: AppSpace.md,
      bottom: ButtonPair(
        AppButton.outline(
          'Hubungi Studio',
          icon: 'phone',
          padding: AppSpace.sm,
          onPressed: () => showContactSheet(context),
        ),
        OrderActionButton(order),
        gap: AppSpace.md,
      ),
      children: [
        _code(context),
        _studio(context),
        PriceCard(
          order.pricing,
          extra: _payment(context),
          // shortcut: belum membuat berkas struk, perlu API atau plugin PDF.
          footer: order.paidAt == null
              ? null
              : AppButton(
                  'Unduh Struk',
                  icon: 'download',
                  iconSize: 20,
                  style: AppButtonStyle.text,
                  onPressed: () => context.toast('Struk tersimpan di ponsel'),
                ),
        ),
        ?policy,
        if (order.status == OrderStatus.unpaid)
          AppButton.outline(
            'Batalkan Pesanan',
            onPressed: () => _cancelUnpaid(context),
          ),
        if (order.canChange(app.now()))
          ButtonPair(
            AppButton.outline(
              'Ubah Jadwal',
              padding: AppSpace.sm,
              onPressed: () => context.push(ReschedulePage(order)),
            ),
            AppButton.outline(
              'Batalkan Pesanan',
              padding: AppSpace.sm,
              onPressed: () => context.push(CancelPage(order)),
            ),
            gap: AppSpace.md,
          ),
        if (order.status == OrderStatus.noShow)
          AppButton(
            'Merasa datang? Laporkan',
            style: AppButtonStyle.text,
            onPressed: () => context.openSupport(order: order),
          ),
      ],
    );
  }

  Widget _code(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      child: Row(
        spacing: AppSpace.lg,
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Salin kode booking ${order.code}',
              excludeSemantics: true,
              child: InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: order.code));
                  context.toast('Kode booking disalin');
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kode Booking',
                      style: AppText.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    Row(
                      spacing: AppSpace.sm,
                      children: [
                        Flexible(
                          child: Text(
                            order.code,
                            style: AppText.subtitle.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        AppIcon('copy', color: colors.textPrimary, size: 20),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          StatusPill.order(context, order.status),
        ],
      ),
    );
  }

  Widget _studio(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          Text(
            'Detail Studio & Lokasi',
            style: AppText.subtitle.copyWith(color: colors.textPrimary),
          ),
          SessionInfo(order, showHours: true, spacing: AppSpace.xs),
          const Divider(),
          Row(
            spacing: AppSpace.md,
            children: [
              AppIcon('location', color: colors.textPrimary, size: 16),
              Expanded(
                child: Text(
                  order.studio.address,
                  style: AppText.caption.copyWith(color: colors.textSecondary),
                ),
              ),
              AppButton.outline(
                'Buka Peta',
                onPressed: () => context.push(MapPage(initial: order.studio)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _payment(BuildContext context) {
    final colors = context.colors;
    Widget row(String label, String value, [Color? color]) => LabelValue(
      label,
      value,
      valueStyle: AppText.caption,
      valueColor: color ?? colors.textSecondary,
    );
    return [
      switch (order.status) {
        _ when order.isPaid => row(
          'Metode Pembayaran',
          'QRIS (Lunas)',
          colors.success,
        ),
        OrderStatus.unpaid => row('Metode Pembayaran', 'QRIS'),
        OrderStatus.checking => row('Metode Pembayaran', 'QRIS (Dicek)'),
        _ => row('Metode Pembayaran', 'QRIS (Belum dibayar)'),
      },
      if (order.status == OrderStatus.unpaid)
        Countdown(
          order.payBefore!,
          builder: (_, left) => row('Sisa Waktu', left),
        ),
      if (order.paidAt case final paidAt?)
        row('Waktu Pembayaran', '${paidAt.dateLabel}, ${paidAt.timeLabel}'),
    ];
  }

  Widget? _policy(BuildContext context) {
    final refund = order.refund;
    switch (order.status) {
      case OrderStatus.unpaid:
        return const InfoBox(
          title: 'Kebijakan Pembatalan',
          text:
              'Belum dibayar, jadi bisa dibatalin tanpa biaya. Setelah '
              'dibayar, ubah jadwal atau batal maksimal H-1.',
        );
      case OrderStatus.active:
        return InfoBox(
          title: 'Kebijakan Pembatalan',
          text: order.canChange(context.app.now())
              ? 'Ubah jadwal atau batal maksimal H-1 sebelum sesi. Batas '
                    'pesanan ini ${order.changeDeadline.dateLabel}.'
              : 'Ubah jadwal atau batal maksimal H-1 sebelum sesi. Pesanan ini '
                    'sudah lewat batasnya. Telat maksimal 15 menit.',
        );
      case OrderStatus.expired:
        return const InfoBox(
          title: 'Waktu bayar habis',
          text: 'Kode QR lewat 5 menit, jadi slotnya dilepas lagi.',
        );
      case OrderStatus.noShow:
        final limit = order.start.add(const Duration(minutes: 15)).timeLabel;
        return InfoBox(
          title: 'Kamu ditandai tidak datang',
          text:
              'Studio menunggu sampai $limit. Sesuai aturan, pembayarannya '
              'nggak bisa dikembalikan.',
        );
      case OrderStatus.cancelled when refund != null:
        return _refund(context, refund);
      default:
        return null;
    }
  }

  Widget _refund(BuildContext context, Refund refund) {
    final amount = rupiah(refund.amount);
    if (refund.sentAt case final sentAt?) {
      return InfoBox(
        title: 'Refund sudah masuk',
        text:
            '$amount sudah balik ke rekening kamu tanggal '
            '${sentAt.dateLabel}.',
      );
    }
    if (refund.onHold) {
      return InfoBox(
        icon: 'warning',
        iconColor: context.colors.accentText,
        title: 'Refund ditahan',
        text:
            'Data rekeningnya belum cocok. $amount dikirim setelah kamu '
            'perbaiki.',
      );
    }
    if (refund.account case final account?) {
      return InfoBox(
        title: 'Refund lagi diproses',
        text:
            '$amount masuk ke rekening kamu dalam 3–7 hari kerja.'
            '${refund.reason == RefundReason.customer ? ' Biaya layanan dan '
                      'aplikasi ${rupiah(Pricing.serviceFee + Pricing.appFee)} '
                      'nggak dikembalikan.' : ''}',
        footer: account.label,
      );
    }
    return InfoBox(
      icon: 'warning',
      iconColor: context.colors.accentText,
      title: refund.reason == RefundReason.studio
          ? 'Studio membatalkan sesi ini'
          : 'Slotnya sudah dipesan orang lain',
      text:
          '${refund.reason == RefundReason.studio ? 'Alat di '
                    '${order.studio.name} rusak.' : 'Uangmu masuk setelah waktu '
                    'bayar habis.'} '
          '$amount kembali penuh, termasuk biaya layanan dan aplikasi. Isi '
          'rekeningnya dulu, ya.',
    );
  }
}

/// shortcut: belum membuka aplikasi lain, perlu url_launcher dan nomor asli.
Future<void> showContactSheet(BuildContext context) async {
  final app = await showAppSheet<String>(
    context,
    title: 'Hubungi Lewat',
    child: Builder(
      builder: (context) => Column(
        children: [
          for (final (icon, name) in const [
            ('chat', 'WhatsApp'),
            ('phone', 'Telepon'),
          ])
            MenuRow(
              icon: icon,
              label: name,
              detail: '0812-xxxx-xxxx',
              showArrow: false,
              dense: true,
              onTap: () => Navigator.pop(context, name),
            ),
        ],
      ),
    ),
  );
  if (app != null && context.mounted) context.toast('Membuka $app');
}
