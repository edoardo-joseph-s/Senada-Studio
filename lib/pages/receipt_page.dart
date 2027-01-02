import 'package:material_ui/material_ui.dart';

import '../models/dates.dart';
import '../models/order.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_page.dart';
import '../widgets/device.dart';
import '../widgets/order_parts.dart';

/// Struk pesanan yang sudah dibayar, disimpan sebagai gambar ke galeri.
class ReceiptPage extends StatefulWidget {
  const ReceiptPage(this.order, {super.key});

  final Order order;

  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> {
  final _area = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final paidAt = order.paidAt!;
    return AppPage(
      title: 'Struk',
      bottom: AppButton(
        'Simpan Struk',
        icon: 'download',
        iconSize: 24,
        onPressed: () =>
            saveToGallery(context, _area, done: 'Struk tersimpan di galeri'),
      ),
      children: [
        RepaintBoundary(
          key: _area,
          child: ColoredBox(
            color: context.colors.background,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                Text(
                  'Senada Studio',
                  style: AppText.title.copyWith(
                    color: context.colors.textPrimary,
                  ),
                ),
                AppCard(
                  child: OrderSummary(
                    order,
                    rows: [
                      ('Metode Pembayaran', 'QRIS'),
                      (
                        'Waktu Pembayaran',
                        '${paidAt.dateLabel}, ${paidAt.timeLabel}',
                      ),
                    ],
                  ),
                ),
                PriceCard(order.pricing),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
