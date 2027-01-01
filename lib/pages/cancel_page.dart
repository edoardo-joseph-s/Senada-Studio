import 'package:material_ui/material_ui.dart';

import '../models/order.dart';
import '../models/studio.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_page.dart';
import '../widgets/choice_list.dart';
import '../widgets/overlays.dart';
import 'refund_page.dart';
import 'schedule_page.dart';

class CancelPage extends StatefulWidget {
  const CancelPage(this.order, {super.key});

  final Order order;

  @override
  State<CancelPage> createState() => _CancelPageState();
}

class _CancelPageState extends State<CancelPage> {
  // shortcut: alasannya belum disimpan, kirim bareng pembatalan ke API nanti.
  static const _reasons = [
    'Jadwal berubah',
    'Salah pilih tanggal atau jam',
    'Ketemu studio lain',
    'Alasan lain',
  ];
  String _reason = _reasons.first;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final order = widget.order;
    return AppPage(
      title: 'Batalkan Pesanan',
      bottom: AppButton(
        'Lanjut',
        onPressed: () => context.push(RefundPage(order)),
      ),
      children: [
        StudioSummary(order.studio, detail: order.scheduleLabel),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.xs,
          children: [
            Text(
              'Kenapa dibatalin?',
              style: AppText.subtitle.copyWith(color: colors.textPrimary),
            ),
            ChoiceList(
              options: _reasons,
              selected: _reason,
              onChanged: (reason) => setState(() => _reason = reason),
            ),
          ],
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              Text(
                'Rincian Refund',
                style: AppText.subtitle.copyWith(color: colors.textPrimary),
              ),
              LabelValue('Total dibayar', rupiah(order.pricing.total)),
              LabelValue(
                'Biaya layanan & aplikasi',
                '−${rupiah(Pricing.serviceFee + Pricing.appFee)}',
              ),
              const Divider(),
              RefundAmount(order.cancelRefund),
              Text(
                'Dana masuk ke rekening yang kamu isi setelah ini, dalam 3–7 '
                'hari kerja.',
                style: AppText.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
