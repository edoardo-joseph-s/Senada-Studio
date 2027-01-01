import 'package:material_ui/material_ui.dart';

import '../models/order.dart';
import '../models/studio.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_page.dart';
import '../widgets/app_text_field.dart';
import '../widgets/overlays.dart';
import '../widgets/result_page.dart';
import '../widgets/order_parts.dart';
import 'navigation.dart';

const _banks = ['BCA', 'BNI', 'BRI', 'Mandiri', 'BSI', 'GoPay', 'DANA'];

class RefundAmount extends StatelessWidget {
  const RefundAmount(this.amount, {super.key});

  final int amount;

  @override
  Widget build(BuildContext context) => LabelValue(
    'Dana kembali',
    rupiah(amount),
    labelStyle: AppText.label,
    valueStyle: AppText.subtitle,
    valueColor: context.colors.accent,
  );
}

/// Isian rekening. Kalau pesanannya belum punya refund, halaman ini sekaligus
/// membatalkan pesanan.
class RefundPage extends StatefulWidget {
  const RefundPage(this.order, {super.key});

  final Order order;

  @override
  State<RefundPage> createState() => _RefundPageState();
}

class _RefundPageState extends State<RefundPage> {
  final _number = TextEditingController();
  final _owner = TextEditingController();
  String? _bank;
  bool _agreed = false;

  Order get order => widget.order;

  /// Diambil sekali supaya halamannya tidak berubah begitu rekening terkirim.
  late final Refund? _refund = order.refund;
  late final bool _fixing = _refund?.onHold ?? false;

  @override
  void dispose() {
    _number.dispose();
    _owner.dispose();
    super.dispose();
  }

  bool get _complete =>
      _bank != null &&
      RegExp(r'^\d{8,20}$').hasMatch(_number.text) &&
      _owner.text.trim().isNotEmpty &&
      _agreed;

  Future<void> _pickBank() async {
    FocusScope.of(context).unfocus();
    final bank = await showAppSheet<String>(
      context,
      title: 'Bank atau e-wallet',
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final bank in _banks)
              InkWell(
                onTap: () => Navigator.pop(context, bank),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
                  child: Text(
                    bank,
                    style: AppText.label.copyWith(
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (bank != null && mounted) setState(() => _bank = bank);
  }

  Future<void> _submit() async {
    final app = context.app;
    final account = RefundAccount(
      bank: _bank!,
      number: _number.text,
      owner: _owner.text.trim(),
    );
    if (_refund != null) {
      app.sendRefundAccount(order, account);
      Navigator.pop(context);
      context.toast('Rekening terkirim');
      return;
    }
    final confirmed = await showAppDialog(
      context,
      title: 'Batalkan pesanan?',
      message:
          'Slot kamu bakal dilepas dan ${rupiah(order.cancelRefund)} '
          'dikembalikan ke kamu.',
      content: Text(
        account.label,
        textAlign: TextAlign.center,
        style: AppText.body.copyWith(color: context.colors.textPrimary),
      ),
      cancel: 'Nggak Jadi',
      confirm: 'Ya, Batalkan',
    );
    if (!confirmed || !mounted) return;
    app.cancelOrder(order, account);
    context.openResult(_CancelledPage(order));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final refund = _refund;
    return AppPage(
      title: _fixing
          ? 'Perbaiki Rekening'
          : refund == null
          ? 'Rekening Refund'
          : 'Isi Rekening Refund',
      bottom: AppButton(
        _fixing
            ? 'Kirim Ulang'
            : refund == null
            ? 'Ajukan Refund'
            : 'Kirim Rekening',
        onPressed: _complete ? _submit : null,
      ),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              RefundAmount(refund?.amount ?? order.cancelRefund),
              if (refund != null) ...[
                for (final (label, value) in [
                  ('Kode booking', order.code),
                  if (!_fixing) ('Jadwal', order.scheduleLabel),
                ])
                  LabelValue(label, value, valueStyle: AppText.caption),
              ],
              Text(switch (refund?.reason) {
                _ when _fixing =>
                  'Refund ditahan karena data rekeningnya belum cocok. Dana '
                      'dikirim setelah kamu perbaiki.',
                RefundReason.studio =>
                  '${order.studio.name} membatalkan sesi ini karena alatnya '
                      'rusak. Semua uangmu kembali, termasuk biaya layanan '
                      'dan aplikasi.',
                RefundReason.latePayment =>
                  'Uangmu masuk setelah slotnya dipesan orang lain. Semuanya '
                      'kembali, termasuk biaya layanan dan aplikasi.',
                _ => 'Dikirim ke rekening di bawah ini dalam 3–7 hari kerja.',
              }, style: AppText.caption.copyWith(color: colors.textSecondary)),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.lg,
          children: [
            AppTextField(
              label: 'Bank atau e-wallet',
              hint: 'Pilih bank',
              value: _bank,
              trailingIcon: 'chevron_down',
              onTap: _pickBank,
            ),
            AppTextField(
              label: 'Nomor rekening',
              hint: 'Ketik nomor rekening',
              controller: _number,
              maxLength: 20,
              keyboardType: TextInputType.number,
              help: 'Kalau pakai e-wallet, isi nomor HP yang terdaftar.',
              onChanged: (_) => setState(() {}),
            ),
            AppTextField(
              label: 'Nama pemilik rekening',
              hint: 'Sama persis dengan di rekening',
              controller: _owner,
              maxLength: 60,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
        MergeSemantics(
          child: InkWell(
            onTap: () => setState(() => _agreed = !_agreed),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
              child: Row(
                spacing: AppSpace.md,
                children: [
                  SizedBox.square(
                    dimension: 20,
                    child: Checkbox(
                      value: _agreed,
                      onChanged: (value) => setState(() => _agreed = value!),
                      activeColor: colors.accent,
                      checkColor: colors.background,
                      side: BorderSide(color: colors.borderStrong),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSpace.xs),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Data rekening sudah benar. Kalau salah, refund bisa gagal '
                      'terkirim.',
                      style: AppText.caption.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CancelledPage extends StatelessWidget {
  const _CancelledPage(this.order);

  final Order order;

  @override
  Widget build(BuildContext context) {
    return ResultPage(
      icon: 'close',
      title: 'Pesanan dibatalkan',
      message: 'Slot kamu sudah dilepas dan dana kamu lagi diproses.',
      actions: [
        AppButton(
          'Lihat Riwayat',
          onPressed: () => context.openOrders(history: true),
        ),
        AppButton.outline('Kembali ke Beranda', onPressed: context.goHome),
      ],
      children: [
        OrderSummaryCard(
          order,
          rows: [
            ('Dana Kembali', rupiah(order.refund!.amount)),
            ('Rekening', order.refund!.account!.masked),
          ],
        ),
        const InfoBox(
          text: 'Dana masuk ke rekening kamu dalam 3–7 hari kerja.',
        ),
      ],
    );
  }
}
