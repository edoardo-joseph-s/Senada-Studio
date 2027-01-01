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
import '../widgets/order_parts.dart';
import '../widgets/overlays.dart';
import '../widgets/result_page.dart';
import 'navigation.dart';
import 'order_detail_page.dart';
import 'studio_detail_page.dart';

/// Satu halaman untuk semua tahap bayar, isinya mengikuti status pesanan.
class PaymentPage extends StatelessWidget {
  const PaymentPage(this.order, {super.key, this.loadQr = _sampleQr});

  final Order order;
  final Future<void> Function() loadQr;

  static Future<void> _sampleQr() async {}

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    context.app;
    final total = '${rupiah(order.pricing.total)} (QRIS)';
    final home = AppButton.outline(
      'Kembali ke Beranda',
      onPressed: context.goHome,
    );
    final grayPill = StatusPill(order.status.label, color: colors.textDisabled);
    return switch (order.status) {
      OrderStatus.unpaid => _QrCode(order, loadQr),
      OrderStatus.checking => ResultPage(
        icon: 'clock',
        title: 'Pembayaranmu lagi dicek',
        message: 'Biasanya selesai dalam 15 menit.',
        actions: [
          AppButton(
            'Cek Status',
            onPressed: () {
              context.app.checkLatePayment(order);
            },
          ),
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
        message: 'Kode QR sudah lewat 5 menit, jadi slot kamu dilepas lagi.',
        actions: [
          AppButton(
            'Pesan Ulang',
            onPressed: () => context.bookStudio(order.studio, replace: true),
          ),
          home,
          AppButton(
            'Sudah terlanjur bayar?',
            style: AppButtonStyle.text,
            onPressed: () => context.app.setStatus(order, OrderStatus.checking),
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
              const TicketTear(),
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpace.lg,
                  AppSpace.sm,
                  AppSpace.lg,
                  AppSpace.lg,
                ),
                child: CheckInQr(size: 132),
              ),
            ],
          ),
        ],
      ),
    };
  }
}

/// QR untuk ditunjukkan ke resepsionis.
class CheckInQr extends StatelessWidget {
  const CheckInQr({super.key, required this.size});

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
        SampleQr(size: size, label: 'Kode QR check-in'),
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
  const _QrCode(this.order, this.loadQr);

  final Order order;
  final Future<void> Function() loadQr;

  @override
  State<_QrCode> createState() => _QrCodeState();
}

class _QrCodeState extends State<_QrCode> {
  late Future<void> _qr = widget.loadQr();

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
                    _qr = widget.loadQr();
                  }),
                )
              // shortcut: belum menyimpan gambar, perlu plugin galeri.
              : AppButton(
                  'Simpan Kode QR',
                  icon: 'download',
                  iconSize: 24,
                  onPressed: ready
                      ? () => context.toast('Kode QR tersimpan di galeri')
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
                CountdownRow(order.payBefore!, label: 'Berakhir dalam'),
                Text(
                  'Batas bayar: ${order.payBefore!.dateLabel}, '
                  '${order.payBefore!.timeLabel}',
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
                      if (snapshot.hasError) _qrError(context) else _qrImage(),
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

  Widget _qrImage() {
    return Center(
      child: Semantics(
        button: true,
        // shortcut: di prototipe, menekan QR dianggap sudah bayar. Ganti
        // dengan status dari penyedia QRIS.
        child: GestureDetector(
          onTap: () => context.app.setStatus(order, OrderStatus.active),
          child: const SampleQr(size: 165, label: 'Kode QR pembayaran'),
        ),
      ),
    );
  }

  Widget _qrError(BuildContext context) {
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
            'Cek koneksi internet kamu, terus coba lagi. Slot kamu masih '
            'disimpan sampai ${order.payBefore!.timeLabel}.',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
