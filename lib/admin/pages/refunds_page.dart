import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/order.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
import '../data/panel_bookings.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

StatusKind _kind(RefundStatus status) => switch (status) {
  RefundStatus.sent => StatusKind.success,
  RefundStatus.failed => StatusKind.failed,
  _ => StatusKind.waiting,
};

class RefundsPage extends StatefulWidget {
  const RefundsPage(this.code, {super.key});

  /// Booking yang langsung dibuka.
  final String? code;

  @override
  State<RefundsPage> createState() => _RefundsPageState();
}

class _RefundsPageState extends State<RefundsPage> {
  RefundStatus? _tab;
  PanelRefund? _selected;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final opened = admin.refunds
        .where((r) => r.booking.code == widget.code)
        .firstOrNull;
    final tab = _tab ?? opened?.status ?? RefundStatus.waiting;
    final shown = admin.refunds.where((r) => r.status == tab).toList();
    final selected = shown.contains(_selected)
        ? _selected
        : shown.contains(opened)
        ? opened
        : shown.firstOrNull;
    return PanelScaffold(
      title: 'Refund',
      area: PanelArea.money,
      children: [
        ToolRow(
          start: [
            FilterTabs(
              {
                for (final status in RefundStatus.values)
                  status: status == RefundStatus.sent
                      ? status.label
                      : '${status.label} (${admin.refundCount(status)})',
              },
              selected: tab,
              onSelected: (status) => setState(() => _tab = status),
            ),
          ],
          end: [
            CsvButton(
              'refund',
              rows: () => [
                ['Kode', 'Penyewa', 'Alasan', 'Dikembalikan', 'Batas kirim'],
                for (final r in shown)
                  [
                    r.booking.code,
                    r.booking.customer,
                    r.reason,
                    r.amount,
                    r.due.dateLabel,
                  ],
              ],
            ),
          ],
        ),
        if (selected == null)
          const EmptyPanel(
            icon: 'refund',
            title: 'Nggak ada refund di sini',
            text: 'Refund baru muncul setelah booking berbayar dibatalkan.',
          )
        else if (tab == RefundStatus.sent)
          PanelTable(
            columns: const [
              PanelColumn('Booking', width: 140),
              PanelColumn('Penyewa dan alasan'),
              PanelColumn('Dikembalikan', width: 120, end: true),
              PanelColumn('Dikirim', width: 120),
              PanelColumn('Diproses oleh', width: 130),
              PanelColumn('Status', width: 120),
            ],
            rows: [
              for (final r in shown)
                PanelRow([
                  PanelText(r.booking.code, strong: true),
                  TwoLines(r.booking.customer, r.reason),
                  rupiah(r.amount),
                  r.sentAt!.dateLabel,
                  r.sentBy!,
                  const StatusDot('Terkirim', StatusKind.success),
                ], onTap: () => context.open('/booking/${r.booking.code}')),
            ],
          )
        else
          TwoColumns(
            sideWidth: 380,
            main: [
              PanelTable(
                columns: const [
                  PanelColumn('Booking', width: 140),
                  PanelColumn('Penyewa dan alasan'),
                  PanelColumn('Dikembalikan', width: 96, end: true),
                  PanelColumn('Batas kirim', width: 120),
                ],
                rows: [
                  for (final r in shown)
                    PanelRow(
                      [
                        PanelText(r.booking.code, strong: true),
                        TwoLines(r.booking.customer, r.reason),
                        rupiah(r.amount),
                        r.due.dateLabel,
                      ],
                      selected: r == selected,
                      onTap: () => setState(() => _selected = r),
                    ),
                ],
                footer: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.screen,
                    vertical: AppSpace.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: PanelText(
                          'Total ${tab.label.toLowerCase()}',
                          muted: true,
                        ),
                      ),
                      PanelText(
                        rupiah(shown.fold(0, (sum, r) => sum + r.amount)),
                        strong: true,
                      ),
                    ],
                  ),
                ),
              ),
              const PanelNote(
                'Refund cuma berlaku kalau dibatalkan maksimal H-1. Sewa dan '
                'PPN dikembalikan penuh, biaya layanan dan aplikasi tidak. '
                'Kirim hanya kalau nama pemilik rekening sama dengan nama '
                'penyewa.',
              ),
            ],
            side: [_RefundCard(selected)],
          ),
      ],
    );
  }
}

class _RefundCard extends StatelessWidget {
  const _RefundCard(this.refund);

  final PanelRefund refund;

  Future<void> _send(BuildContext context) async {
    final admin = context.admin;
    final account = refund.account!;
    final confirmed = await showPanelDialog(
      context,
      title: 'Kirim refund ${rupiah(refund.amount)}?',
      text: 'Setelah dikirim, prosesnya nggak bisa ditarik.',
      confirm: 'Kirim Refund',
      children: (_, _) => [
        SummaryBox([
          InfoRow('Booking', refund.booking.code),
          InfoRow('Rekening', '${account.bank} · ${account.number}'),
          InfoRow('Nama pemilik', account.owner),
          const InfoRow('Perkiraan masuk', '3–7 hari kerja'),
          InfoRow('Dicatat atas nama', admin.account!.name),
        ]),
      ],
    );
    if (!confirmed || !context.mounted) return;
    admin.act(
      'Mengirim refund ${rupiah(refund.amount)}',
      refund.booking.code,
      () {
        refund
          ..status = RefundStatus.sent
          ..sentAt = admin.now()
          ..sentBy = admin.account!.name;
      },
    );
    context.toast('Refund dikirim');
  }

  void _askAccount(BuildContext context) {
    context.admin.act(
      'Meminta perbaikan rekening refund',
      refund.booking.code,
      () => refund
        ..status = RefundStatus.needsAccount
        ..account = null,
    );
    context.toast('Penyewa diminta memperbaiki rekening');
  }

  @override
  Widget build(BuildContext context) {
    final booking = refund.booking;
    final account = refund.account;
    final fees = refund.amount < booking.pricing.total;
    VoidCallback? edit(VoidCallback action) =>
        context.ifCanEdit(PanelArea.money, action);
    return PanelCard(
      title: booking.code,
      trailing: StatusDot(
        refund.status == RefundStatus.needsAccount
            ? 'Belum diisi'
            : refund.status.label,
        _kind(refund.status),
      ),
      spacing: AppSpace.md,
      children: [
        InfoRow('Penyewa', booking.customer),
        InfoRow('Studio', booking.studio.panelName),
        InfoRow('Ruangan', booking.roomLabel),
        InfoRow('Jadwal', '${booking.start.dayMonth} · ${booking.timeRange}'),
        InfoRow(
          'Dibatalkan',
          '${refund.cancelledAt.dateLabel}, ${refund.cancelledAt.timeLabel}',
        ),
        const Divider(),
        InfoRow('Total dibayar', rupiah(booking.pricing.total)),
        if (fees) ...[
          InfoRow('Biaya layanan', '−${rupiah(Pricing.serviceFee)}'),
          InfoRow('Biaya aplikasi', '−${rupiah(Pricing.appFee)}'),
        ],
        const Divider(),
        InfoRow('Dikembalikan', rupiah(refund.amount), strong: true),
        const Divider(),
        if (account == null) ...[
          const PanelNote('Penyewa belum mengisi rekening refund di aplikasi.'),
          PanelButton(
            'Ingatkan Penyewa',
            onPressed: edit(
              () => context.toast('Penyewa diminta mengisi rekening refund'),
            ),
          ),
        ] else ...[
          InfoRow('Bank', account.bank),
          InfoRow('Nomor rekening', account.number),
          InfoRow('Nama pemilik', account.owner),
          if (!refund.accountMatches)
            const PanelNote(
              'Nama pemilik rekening beda dengan nama penyewa, jadi belum '
              'bisa dikirim.',
            ),
          PanelButton(
            refund.status == RefundStatus.failed
                ? 'Kirim Ulang'
                : 'Proses Refund',
            onPressed: refund.accountMatches
                ? edit(() => _send(context))
                : null,
          ),
          PanelButton.outline(
            'Minta Perbaiki Rekening',
            onPressed: edit(() => _askAccount(context)),
          ),
        ],
        PanelButton.outline(
          'Lihat Booking',
          onPressed: () => context.open('/booking/${booking.code}'),
        ),
      ],
    );
  }
}
