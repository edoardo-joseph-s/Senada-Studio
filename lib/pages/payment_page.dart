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
import '../widgets/device.dart';
import '../widgets/order_parts.dart';
import '../widgets/overlays.dart';
import '../widgets/result_page.dart';
import 'navigation.dart';
import 'order_detail_page.dart';
import 'studio_detail_page.dart';

/// Satu halaman untuk semua tahap bayar, isinya mengikuti status pesanan.
class PaymentPage extends StatelessWidget {
  const PaymentPage(this.initial, {super.key});

  final Order initial;

  Future<void> _check(BuildContext context) async {
    Order? checked;
    await context.attempt(() async {
      checked = await context.app.checkPayment(initial);
    });
    if (checked == null || !context.mounted) return;
    if (checked!.status == OrderStatus.expired) {
      context.toast('Pembayarannya belum masuk', icon: 'info');
    } else if (checked!.status == OrderStatus.checking) {
      context.toast('Masih dicek tim Senada', icon: 'clock');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final order = context.app.latest(initial);
    final total = '${rupiah(order.pricing.total)} (QRIS)';
    final home = AppButton.outline(
      'Kembali ke Beranda',
      onPressed: context.goHome,
    );
    final grayPill = StatusPill(order.status.label, color: colors.textDisabled);
    return switch (order.status) {
      OrderStatus.unpaid => _QrCode(order),
      OrderStatus.checking => ResultPage(
        icon: 'clock',
        title: 'Pembayaranmu lagi dicek',
        message: 'Biasanya selesai dalam 15 menit.',
        actions: [
          AppButton('Cek Status', onPressed: () => _check(context)),
          home,
        ],
        children: [
          AppCard(
            child: OrderSummary(
              order,
              pill: grayPill,
              rows: [('Total', total)],
            ),
          ),
          const InfoBox(
            text: 'Jangan bayar dua kali. Hasilnya juga dikirim lewat notifikasi.',
          ),
        ],
      ),
      OrderStatus.expired => ResultPage(
        icon: 'clock',
        title: 'Waktu bayar habis',
        message: 'Kode QR sudah kedaluwarsa, jadi slot kamu dilepas lagi.',
        actions: [
          AppButton(
            'Pesan Ulang',
            onPressed: () => context.bookStudio(order.studio, replace: true),
          ),
          home,
          AppButton(
            'Sudah terlanjur bayar?',
            style: AppButtonStyle.text,
            onPressed: () => _check(context),
          ),
        ],
        children: [
          AppCard(
            child: OrderSummary(
              order,
              pill: grayPill,
              rows: [('Total', total)],
            ),
          ),
          const InfoBox(
            text:
                'Slot yang sama masih bisa kamu pesan selama belum diambil '
                'orang lain.',
          ),
        ],
      ),
      OrderStatus.cancelled => OrderDetailPage(order),
      _ => ResultPage(
        icon: 'check',
        title: 'Pembayaran berhasil',
        message: 'Booking kamu sudah dikonfirmasi.',
        actions: [
          AppButton('Lihat Pesanan', onPressed: context.openOrders),
          home,
        ],
        children: [
          TicketFrame(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.lg,
                  AppSpace.lg,
                  AppSpace.lg,
                  AppSpace.sm,
                ),
                child: OrderSummary(
                  order,
                  pill: StatusPill('Lunas', color: colors.success),
                  rows: [('Total Dibayar', total)],
                ),
              ),
              if (order.checkInQr case final qr?) ...[
                const TicketTear(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.lg,
                    AppSpace.sm,
                    AppSpace.lg,
                    AppSpace.lg,
                  ),
                  child: CheckInQr(qr, size: 132),
                ),
              ],
            ],
          ),
        ],
      ),
    };
  }
}

/// QR untuk ditunjukkan ke resepsionis.
class CheckInQr extends StatelessWidget {
  const CheckInQr(this.data, {super.key, required this.size});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      spacing: AppSpace.md,
      children: [
        Text(
          'QR Check-in',
          style: AppText.subtitle.copyWith(color: colors.textPrimary),
        ),
        QrBox(data, size: size, label: 'Kode QR check-in'),
        Text(
          'Tunjukkan QR ini ke resepsionis pas kamu datang.',
          textAlign: TextAlign.center,
          style: AppText.caption.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

class _QrCode extends StatefulWidget {
  const _QrCode(this.order);

  final Order order;

  @override
  State<_QrCode> createState() => _QrCodeState();
}

class _QrCodeState extends State<_QrCode> {
  Future<({String? text, String? image})>? _qr;
  final _area = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _qr ??= context.app.paymentQr(order);
  }

  Order get order => widget.order;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return FutureBuilder(
      future: _qr,
      builder: (context, snapshot) {
        final ready =
            snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError;
        return AppPage(
          title: 'Kode Pembayaran',
          bottom: snapshot.hasError
              ? AppButton(
                  'Coba Lagi',
                  onPressed: () => setState(() {
                    _qr = context.app.paymentQr(order);
                  }),
                )
              : AppButton(
                  'Simpan Kode QR',
                  icon: 'download',
                  iconSize: 24,
                  onPressed: ready
                      ? () => saveToGallery(
                          context,
                          _area,
                          done: 'Kode QR tersimpan di galeri',
                        )
                      : null,
                ),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.xs,
              children: [
                Text(
                  'Menunggu Pembayaran',
                  style: AppText.title.copyWith(color: colors.textPrimary),
                ),
                Text(
                  rupiah(order.pricing.total),
                  style: AppText.display.copyWith(color: colors.accent),
                ),
                const SizedBox(height: AppSpace.xs),
                CountdownRow(order.payBefore, label: 'Berakhir dalam'),
                Text(
                  'Batas bayar: ${order.payBefore.dateLabel}, '
                  '${order.payBefore.timeLabel}',
                  style: caption,
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.sm,
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.md,
                    children: [
                      Row(
                        spacing: AppSpace.sm,
                        children: [
                          AppIcon('qris', color: colors.textPrimary),
                          Text(
                            'QRIS',
                            style: AppText.subtitle.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      if (snapshot.hasError)
                        _qrError(context, snapshot.error!)
                      else
                        _qrImage(snapshot.data),
                    ],
                  ),
                ),
                if (ready)
                  Text(
                    'Pencet Simpan Kode QR atau screenshot layar ini.',
                    style: caption,
                  ),
              ],
            ),
            if (!snapshot.hasError)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.sm,
                children: [
                  Text(
                    'Cara Bayar dengan QRIS',
                    style: AppText.title.copyWith(color: colors.textPrimary),
                  ),
                  for (final (index, step) in const [
                    'Simpan kode QR atau screenshot layar ini.',
                    'Buka aplikasi m-banking atau e-wallet kamu.',
                    'Upload gambar QR-nya, atau scan langsung.',
                    'Cek nominalnya, terus bayar.',
                  ].indexed)
                    BulletText(step, marker: '${index + 1}.'),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _qrImage(({String? text, String? image})? qr) {
    const label = 'Kode QR pembayaran';
    return Center(
      child: RepaintBoundary(
        key: _area,
        child: switch (qr) {
          (:final text?, image: _) => QrBox(text, size: 200, label: label),
          (text: _, :final image?) => Image.network(
            image,
            width: 200,
            height: 200,
            semanticLabel: label,
          ),
          _ => const SizedBox.square(
            dimension: 200,
            child: LoadState(null, onRetry: _nothing),
          ),
        },
      ),
    );
  }

  static void _nothing() {}

  Widget _qrError(BuildContext context, Object error) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpace.xxl,
        bottom: AppSpace.xxl + AppSpace.sm,
      ),
      child: Column(
        spacing: AppSpace.xs,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: colors.border,
            child: AppIcon('warning', color: colors.error),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'Kode QR gagal dimuat',
            style: AppText.subtitle.copyWith(color: colors.textPrimary),
          ),
          Text(
            '$error Slot kamu masih disimpan sampai '
            '${order.payBefore.timeLabel}.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
