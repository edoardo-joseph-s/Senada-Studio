import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/dates.dart';
import '../models/order.dart';
import '../models/studio.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';
import 'app_icon.dart';

/// Label kecil berbentuk pil, mis. status pesanan.
class StatusPill extends StatelessWidget {
  const StatusPill(
    this.label, {
    super.key,
    this.color,
    this.fill,
    this.outlined = false,
  });

  factory StatusPill.order(BuildContext context, OrderStatus status) {
    final colors = context.colors;
    return StatusPill(
      status.label,
      outlined: status == OrderStatus.unpaid,
      fill: status == OrderStatus.active ? colors.accentSubtle : null,
      color: switch (status) {
        OrderStatus.active || OrderStatus.playing => colors.accentText,
        OrderStatus.cancelled => colors.error,
        OrderStatus.done => colors.textSecondary,
        _ => colors.textDisabled,
      },
    );
  }

  final String label;
  final Color? color;
  final Color? fill;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: outlined ? colors.background : fill ?? colors.surface,
        border: outlined ? Border.all(color: colors.textDisabled) : null,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        label,
        style: AppText.caption.copyWith(color: color ?? colors.textSecondary),
      ),
    );
  }
}

/// Sisa waktu bayar yang berjalan tiap detik.
class Countdown extends StatefulWidget {
  const Countdown(this.until, {super.key, required this.builder});

  final DateTime until;
  final Widget Function(BuildContext context, String left) builder;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  late final _timer = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.until.difference(context.app.now());
    return widget.builder(
      context,
      countdownLabel(left.isNegative ? Duration.zero : left),
    );
  }
}

/// Ikon jam, keterangan, dan sisa waktu dalam pil.
class CountdownRow extends StatelessWidget {
  const CountdownRow(this.until, {super.key, required this.label});

  final DateTime until;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.sm,
      children: [
        AppIcon('clock', color: colors.textPrimary, size: 16),
        Flexible(
          child: Text(
            label,
            style: AppText.caption.copyWith(color: colors.textSecondary),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.sm,
            vertical: AppSpace.xs,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.full),
          ),
          child: Countdown(
            until,
            builder: (_, left) => Text(
              left,
              style: AppText.label.copyWith(
                color: colors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class PriceCard extends StatelessWidget {
  const PriceCard(
    this.pricing, {
    super.key,
    this.extra = const [],
    this.footer,
  });

  final Pricing pricing;
  final List<Widget> extra;

  /// Tombol teks di dasar kartu. Jarak bawahnya sudah ada di dalam tombol.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      padding: EdgeInsets.fromLTRB(
        AppSpace.lg,
        AppSpace.lg,
        AppSpace.lg,
        footer == null ? AppSpace.lg : AppSpace.xxs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.xs,
        children: [
          Text(
            'Rincian Pembayaran',
            style: AppText.subtitle.copyWith(color: colors.textPrimary),
          ),
          LabelValue(
            'Sewa Studio (${pricing.hours} jam × ${rupiah(pricing.pricePerHour)})',
            rupiah(pricing.rent),
          ),
          LabelValue('Biaya Layanan', rupiah(pricing.serviceFee)),
          LabelValue('Biaya Aplikasi', rupiah(pricing.appFee)),
          LabelValue('PPN (${pricing.taxPercent}%)', rupiah(pricing.tax)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.sm),
            child: Divider(),
          ),
          LabelValue(
            'Total Pembayaran',
            rupiah(pricing.total),
            labelStyle: AppText.subtitle,
            valueStyle: AppText.subtitle,
            valueColor: colors.accent,
          ),
          ...extra,
          if (footer != null) ...[
            const Padding(
              padding: EdgeInsets.only(top: AppSpace.sm),
              child: Divider(),
            ),
            footer!,
          ],
        ],
      ),
    );
  }
}

/// Kode booking, studio, dan jadwal. Dipakai di kartu hasil dan e-ticket.
class OrderSummary extends StatelessWidget {
  const OrderSummary(
    this.order, {
    super.key,
    this.pill,
    this.showSchedule = true,
    this.rows = const [],
  });

  final Order order;
  final Widget? pill;
  final bool showSchedule;

  /// Baris tambahan di bawah, mis. `('Total Dibayar', 'Rp340.000 (QRIS)')`.
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        Row(
          spacing: AppSpace.sm,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Kode Booking', style: caption),
                  Text(
                    order.code,
                    style: AppText.title.copyWith(color: colors.textPrimary),
                  ),
                ],
              ),
            ),
            ?pill,
          ],
        ),
        const Divider(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              order.studio.name,
              style: AppText.subtitle.copyWith(color: colors.textPrimary),
            ),
            Text(order.studio.location, style: caption),
          ],
        ),
        Column(
          spacing: AppSpace.sm,
          children: [
            for (final (label, value) in [
              if (showSchedule) ...[
                ('Tanggal', order.start.longLabel),
                ('Waktu', '${order.timeRange} (${order.pricing.hours} jam)'),
              ],
              ('Ruangan', order.roomLabel),
              ...rows,
            ])
              LabelValue(label, value, valueStyle: AppText.label),
          ],
        ),
      ],
    );
  }
}

/// QR di kotak putih, supaya terbaca di mode gelap.
class QrBox extends StatelessWidget {
  const QrBox(this.data, {super.key, required this.size, required this.label});

  final String data;
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: BoxDecoration(
        color: AppColors.alwaysLight,
        borderRadius: BorderRadius.circular(AppRadius.tag),
      ),
      child: Semantics(
        container: true,
        image: true,
        label: label,
        excludeSemantics: true,
        child: QrImageView(data: data, size: size, padding: EdgeInsets.zero),
      ),
    );
  }
}

/// Garis putus dengan lekukan di kiri dan kanan, seperti sobekan tiket.
/// Taruh di kolom yang selebar [TicketFrame].
class TicketTear extends StatelessWidget {
  const TicketTear({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget notch(Alignment visibleHalf) => ClipRect(
      child: Align(
        alignment: visibleHalf,
        widthFactor: 0.5,
        child: Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: colors.background,
            shape: BoxShape.circle,
            border: Border.all(color: colors.border),
          ),
        ),
      ),
    );
    return SizedBox(
      height: 16,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            left: AppSpace.lg,
            right: AppSpace.lg,
            child: CustomPaint(painter: _DashPainter(colors.border)),
          ),
          // -1 menutup garis tepi tiket.
          Positioned(left: -1, child: notch(Alignment.centerRight)),
          Positioned(right: -1, child: notch(Alignment.centerLeft)),
        ],
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(x + 6, size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

class TicketFrame extends StatelessWidget {
  const TicketFrame({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// [OrderSummary] dalam kartu, untuk halaman hasil.
class OrderSummaryCard extends StatelessWidget {
  const OrderSummaryCard(this.order, {super.key, required this.rows});

  final Order order;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) => AppCard(
    child: OrderSummary(
      order,
      pill: StatusPill.order(context, order.status),
      rows: rows,
    ),
  );
}
