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
import 'payment_page.dart';

class TicketPage extends StatelessWidget {
  const TicketPage(this.order, {super.key});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final today = context.app.now().dateOnly;
    return AppPage(
      title: 'E-Ticket',
      spacing: AppSpace.lg,
      // shortcut: belum menyimpan gambar, perlu plugin galeri.
      bottom: AppButton(
        'Simpan E-Ticket',
        icon: 'download',
        iconSize: 24,
        onPressed: () => context.toast('E-Ticket tersimpan di galeri'),
      ),
      children: [
        TicketFrame(
          children: [
            _session(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.lg,
                AppSpace.lg,
                AppSpace.sm,
              ),
              child: GestureDetector(
                // shortcut: di prototipe, menekan QR dianggap sudah discan
                // resepsionis. Ganti dengan status dari server.
                onTap: order.start.dateOnly == today
                    ? () => context.toast('Check-in berhasil')
                    : null,
                child: const CheckInQr(size: 198),
              ),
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
        const InfoBox(
          text:
              'Telat maksimal 15 menit. Ubah jadwal atau batal maksimal H-1 '
              'sebelum sesi.',
        ),
      ],
    );
  }

  /// Selalu gelap, juga di mode gelap.
  Widget _session(BuildContext context) {
    const light = AppColors.alwaysLight;
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: light);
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
              Text('$sessionHours jam di ${order.room}', style: caption),
            ],
          ),
          ExcludeSemantics(
            child: Column(
              spacing: AppSpace.sm,
              children: [
                Row(
                  spacing: AppSpace.xxs,
                  children: [
                    for (final hour in AppState.hours)
                      Expanded(
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: light.withValues(
                              alpha:
                                  hour >= order.start.hour &&
                                      hour < order.start.hour + sessionHours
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
                    for (final hour in const [10, 14, 18, 22])
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('$hour:00', style: caption),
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
