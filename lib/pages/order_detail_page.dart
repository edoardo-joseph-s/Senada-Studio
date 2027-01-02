import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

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
  const OrderDetailPage(this.initial, {super.key});

  final Order initial;

  Future<void> _cancelUnpaid(BuildContext context, Order order) async {
    final confirmed = await showAppDialog(
      context,
      title: 'Batalkan booking?',
      message:
          'Slot kamu bakal dilepas. Kamu belum bayar, jadi nggak ada biaya.',
      cancel: 'Nggak Jadi',
      confirm: 'Ya, Batalkan',
    );
    // Waktunya bisa habis selama dialog terbuka.
    if (!confirmed || !context.mounted) return;
    if (context.app.latest(order).status != OrderStatus.unpaid) return;
    final done = await context.attempt(() => context.app.cancelOrder(order));
    if (!done || !context.mounted) return;
    context.openOrders(
      history: true,
      message: 'Booking dibatalkan',
      icon: 'check',
    );
  }

  Future<void> _reportArrival(BuildContext context, Order order) async {
    if (await context.attempt(() => context.app.reportArrival(order)) &&
        context.mounted) {
      context.toast('Laporan terkirim ke studio');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final order = app.latest(initial);
    final policy = _policy(context, order);
    return AppPage(
      title: 'Detail Pesanan',
      spacing: AppSpace.md,
      bottom: ButtonPair(
        AppButton.outline(
          'Hubungi Studio',
          icon: 'phone',
          padding: AppSpace.sm,
          onPressed: () => showContactSheet(context, order),
        ),
        OrderActionButton(order),
        gap: AppSpace.md,
      ),
      children: [
        _code(context, order),
        _studio(context, order),
        PriceCard(
          order.pricing,
          extra: _payment(context, order),
          // shortcut: belum membuat berkas struk, perlu plugin PDF.
          footer: order.paidAt == null
              ? null
              : AppButton(
                  'Unduh Struk',
                  icon: 'download',
                  iconSize: 20,
                  style: AppButtonStyle.text,
                  onPressed: () => context.comingSoon('Struk'),
                ),
        ),
        ?policy,
        if (order.status == OrderStatus.unpaid)
          AppButton.outline(
            'Batalkan Pesanan',
            onPressed: () => _cancelUnpaid(context, order),
          ),
        if (order.canChange)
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
          )
        else if (order.canCancel && order.status == OrderStatus.active)
          AppButton.outline(
            'Batalkan Pesanan',
            onPressed: () => context.push(CancelPage(order)),
          ),
        if (order.status == OrderStatus.noShow)
          AppButton(
            order.reportedArrival
                ? 'Laporan sudah dikirim ke studio'
                : 'Merasa datang? Laporkan',
            style: AppButtonStyle.text,
            onPressed: order.reportedArrival
                ? null
                : () => _reportArrival(context, order),
          ),
      ],
    );
  }

  Widget _code(BuildContext context, Order order) {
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

  Widget _studio(BuildContext context, Order order) {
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

  List<Widget> _payment(BuildContext context, Order order) {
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
          order.payBefore,
          builder: (_, left) => row('Sisa Waktu', left),
        ),
      if (order.paidAt case final paidAt?)
        row('Waktu Pembayaran', '${paidAt.dateLabel}, ${paidAt.timeLabel}'),
    ];
  }

  Widget? _policy(BuildContext context, Order order) {
    final refund = order.refund;
    switch (order.status) {
      case OrderStatus.unpaid:
        return const InfoBox(
          title: 'Kebijakan Pembatalan',
          text:
              'Belum dibayar, jadi bisa dibatalin tanpa biaya. Setelah '
              'dibayar, ada batas waktu buat ubah jadwal atau batal.',
        );
      case OrderStatus.active:
        return InfoBox(
          title: 'Kebijakan Pembatalan',
          text: order.canChange
              ? 'Ubah jadwal atau batal paling lambat '
                    '${order.changeDeadline.dateLabel}.'
              : 'Batas ubah jadwal pesanan ini '
                    '${order.changeDeadline.dateLabel}, jadi sudah lewat. '
                    'Telat maksimal ${order.lateMinutes} menit.',
        );
      case OrderStatus.expired:
        return const InfoBox(
          title: 'Waktu bayar habis',
          text: 'Kode QR sudah kedaluwarsa, jadi slotnya dilepas lagi.',
        );
      case OrderStatus.noShow:
        final limit = order.start
            .add(Duration(minutes: order.lateMinutes))
            .timeLabel;
        return InfoBox(
          title: 'Kamu ditandai tidak datang',
          text:
              'Studio menunggu sampai $limit. Sesuai aturan, pembayarannya '
              'nggak bisa dikembalikan.',
        );
      case OrderStatus.cancelled when refund != null:
        return _refund(context, order, refund);
      default:
        return null;
    }
  }

  Widget _refund(BuildContext context, Order order, Refund refund) {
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
        text: '${refund.problem} $amount dikirim setelah kamu perbaiki.',
      );
    }
    if (refund.account case final account?) {
      return InfoBox(
        title: 'Refund lagi diproses',
        text:
            '$amount masuk ke rekening kamu dalam 3–7 hari kerja.'
            '${refund.reason == RefundReason.customer ? ' Biaya layanan dan '
                      'aplikasi ${rupiah(order.pricing.fees)} '
                      'nggak dikembalikan.' : ''}',
        footer: account.label,
      );
    }
    return InfoBox(
      icon: 'warning',
      iconColor: context.colors.accentText,
      title: refund.reason == RefundReason.latePayment
          ? 'Slotnya sudah dipesan orang lain'
          : 'Sesi ini dibatalkan',
      text:
          '${refund.reason == RefundReason.latePayment ? 'Uangmu masuk setelah '
                    'waktu bayar habis.' : 'Alasannya: ${refund.reasonText}.'} '
          '${refund.reason == RefundReason.customer ? '$amount kembali ke kamu.' : '$amount '
                    'kembali penuh, termasuk biaya layanan dan aplikasi.'} '
          'Isi rekeningnya dulu, ya.',
    );
  }
}

Future<void> showContactSheet(BuildContext context, Order order) async {
  ({String whatsapp, String phone})? contact;
  await context.attempt(() async {
    contact = await context.app.contact(order);
  });
  if (contact == null || !context.mounted) return;
  final (:whatsapp, :phone) = contact!;
  final options = [
    if (whatsapp.isNotEmpty)
      (
        'chat',
        'WhatsApp',
        whatsapp,
        Uri.https(
          'wa.me',
          '/${whatsapp.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp('^0'), '62')}',
        ),
      ),
    if (phone.isNotEmpty)
      ('phone', 'Telepon', phone, Uri(scheme: 'tel', path: phone)),
  ];
  if (options.isEmpty) {
    context.toast('Studio ini belum mengisi kontak', icon: 'info');
    return;
  }
  final link = await showAppSheet<Uri>(
    context,
    title: 'Hubungi Lewat',
    child: Builder(
      builder: (context) => Column(
        children: [
          for (final (icon, name, number, link) in options)
            MenuRow(
              icon: icon,
              label: name,
              detail: number,
              showArrow: false,
              dense: true,
              onTap: () => Navigator.pop(context, link),
            ),
        ],
      ),
    ),
  );
  if (link == null) return;
  final opened = await launchUrl(
    link,
    mode: LaunchMode.externalApplication,
  ).onError((_, _) => false);
  if (!opened && context.mounted) {
    context.toast('Aplikasinya belum bisa dibuka', icon: 'info');
  }
}
