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
import '../widgets/device.dart';
import 'payment_page.dart';

class TicketPage extends StatefulWidget {
  const TicketPage(this.order, {super.key});

  final Order order;

  @override
  State<TicketPage> createState() => _TicketPageState();
}

class _TicketPageState extends State<TicketPage> {
  final _area = GlobalKey();
  late Order order;

  @override
  Widget build(BuildContext context) {
    order = context.app.latest(widget.order);
    return AppPage(
      title: 'E-Ticket',
      spacing: AppSpace.lg,
      bottom: AppButton(
        'Simpan E-Ticket',
        icon: 'download',
        iconSize: 24,
        onPressed: order.checkInQr == null
            ? null
            : () => saveToGallery(
                context,
                _area,
                done: 'E-Ticket tersimpan di galeri',
              ),
      ),
      children: [
        RepaintBoundary(
          key: _area,
          child: TicketFrame(
            children: [
              _session(context),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.lg,
                  AppSpace.lg,
                  AppSpace.lg,
                  AppSpace.sm,
                ),
                child: switch (order.checkInQr) {
                  final qr? => CheckInQr(qr, size: 198),
                  null => Text(
                    'E-Ticket ini sudah nggak berlaku.',
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
                },
              ),
              const TicketTear(),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.lg,
                  AppSpace.sm,
                  AppSpace.lg,
                  AppSpace.lg,
                ),
                child: OrderSummary(
                  order,
                  showSchedule: false,
                  rows: [
                    ('Total Dibayar', '${rupiah(order.pricing.total)} (QRIS)'),
                  ],
                ),
              ),
            ],
          ),
        ),
        InfoBox(
          text:
              'Telat maksimal ${order.lateMinutes} menit. Ubah jadwal atau '
              'batal paling lambat ${order.changeDeadline.dateLabel}.',
        ),
      ],
    );
  }

  /// Selalu gelap, juga di mode gelap.
  Widget _session(BuildContext context) {
    const light = AppColors.alwaysLight;
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: light);
    final day = context.app.schedule(order.studio, order.start);
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: const BoxDecoration(
        color: AppColors.alwaysDark,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card - 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          Row(
            spacing: AppSpace.sm,
            children: [
              Expanded(
                child: Text(
                  order.start.longLabel,
                  style: AppText.body.copyWith(color: light),
                ),
              ),
              StatusPill(
                order.status.label,
                color: colors.accentText,
                fill: colors.accentSubtle,
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                order.timeRange,
                style: AppText.display.copyWith(color: light),
              ),
              Text(
                '${order.pricing.hours} jam di ${order.room}',
                style: caption,
              ),
            ],
          ),
          if (day != null)
            ExcludeSemantics(
              child: Column(
                spacing: AppSpace.sm,
                children: [
                  Row(
                    spacing: AppSpace.xxs,
                    children: [
                      for (var hour = day.open; hour < day.close; hour++)
                        Expanded(
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(
                              color: light.withValues(
                                alpha:
                                    hour >= order.start.hour &&
                                        hour <
                                            order.start.hour +
                                                order.pricing.hours
                                    ? 1
                                    : 0.25,
                              ),
                              borderRadius: BorderRadius.circular(AppSpace.xxs),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < 4; i++)
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              hourLabel(
                                day.open + (day.close - day.open) * i ~/ 3,
                              ),
                              style: caption,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
