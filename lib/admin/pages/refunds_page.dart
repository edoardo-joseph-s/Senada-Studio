import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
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
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final opened = admin.refunds
        .where((b) => b.code == widget.code)
        .firstOrNull;
    final tab = _tab ?? opened?.refund!.status ?? RefundStatus.waiting;
    final shown = admin.refunds.where((b) => b.refund!.status == tab).toList();
    final selected =
        shown.where((b) => b.code == (_selected ?? widget.code)).firstOrNull ??
        shown.firstOrNull;
    String date(PanelRefund refund) =>
        (refund.sentAt ?? refund.due)?.dateLabel ?? '—';
    final dateTitle = tab == RefundStatus.sent ? 'Dikirim' : 'Batas kirim';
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
                ['Kode', 'Penyewa', 'Alasan', 'Dikembalikan', dateTitle],
                for (final b in shown)
                  [
                    b.code,
                    b.customer,
                    b.refund!.reason,
                    b.refund!.amount,
                    date(b.refund!),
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
        else
          TwoColumns(
            sideWidth: 380,
            main: [
              PanelTable(
                columns: [
                  const PanelColumn('Booking', width: 140),
                  const PanelColumn('Penyewa dan alasan'),
                  const PanelColumn('Dikembalikan', width: 96, end: true),
                  PanelColumn(dateTitle, width: 120),
                ],
                rows: [
                  for (final b in shown)
                    PanelRow(
                      [
                        PanelText(b.code, strong: true),
                        TwoLines(b.customer, b.refund!.reason),
                        rupiah(b.refund!.amount),
                        date(b.refund!),
                      ],
                      selected: b == selected,
                      onTap: () => setState(() => _selected = b.code),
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
                        rupiah(
                          shown.fold(0, (sum, r) => sum + r.refund!.amount),
                        ),
                        strong: true,
                      ),
                    ],
                  ),
                ),
              ),
              const PanelNote(
                'Kalau penyewa yang membatalkan, sewa dan PPN dikembalikan '
                'penuh, biaya layanan dan aplikasi tidak. '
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
  const _RefundCard(this.booking);

  final PanelBooking booking;
  PanelRefund get refund => booking.refund!;

  Future<void> _act(
    BuildContext context,
    String action,
    String done, [
    String? reason,
  ]) async {
    final admin = context.admin;
    final ok = await context.attempt(
      () => admin.act(
        'POST',
        '/bookings/${booking.code}/refund',
        const {'bookings'},
        {'aksi': action, 'alasan': ?reason},
      ),
    );
    if (ok && context.mounted) context.toast(done);
  }

  /// Meminta alasan lalu menjalankan [action].
  Future<void> _explain(
    BuildContext context,
    String action, {
    required String title,
    required String text,
    required String confirm,
    required String hint,
    required String done,
  }) async {
    var reason = '';
    final confirmed = await showPanelDialog(
      context,
      title: title,
      text: text,
      confirm: confirm,
      canConfirm: () => reason.trim().isNotEmpty,
      children: (_, update) => [
        PanelField(
          'Alasan',
          hint: hint,
          maxLength: 200,
          onChanged: (text) {
            reason = text;
            update();
          },
        ),
      ],
    );
    if (!confirmed || !context.mounted) return;
    await _act(context, action, done, reason.trim());
  }

  Future<void> _send(BuildContext context) async {
    final admin = context.admin;
    final account = refund.account!;
    final confirmed = await showPanelDialog(
      context,
      title: 'Kirim refund ${rupiah(refund.amount)}?',
      text:
          'Transfer dulu uangnya, lalu catat di sini. Penyewa langsung dapat '
          'notifikasi.',
      confirm: 'Kirim Refund',
      children: (_, _) => [
        SummaryBox([
          InfoRow('Booking', booking.code),
          InfoRow('Rekening', '${account.bank} · ${account.number}'),
          InfoRow('Nama pemilik', account.owner),
          InfoRow('Dicatat atas nama', admin.account!.name),
        ]),
      ],
    );
    if (!confirmed || !context.mounted) return;
    await _act(context, 'kirim', 'Refund dicatat terkirim');
  }

  @override
  Widget build(BuildContext context) {
    final account = refund.account;
    final fees = refund.amount < booking.total;
    VoidCallback? edit(VoidCallback action) =>
        context.ifCanEdit(PanelArea.money, action);
    return PanelCard(
      title: booking.code,
      trailing: StatusDot(
        refund.status == RefundStatus.needsAccount
            ? (account == null ? 'Belum diisi' : 'Belum cocok')
            : refund.status.label,
        _kind(refund.status),
      ),
      spacing: AppSpace.md,
      children: [
        InfoRow('Penyewa', booking.customer),
        InfoRow('Studio', booking.studio),
        InfoRow('Ruangan', booking.roomLabel),
        InfoRow('Jadwal', '${booking.start.dayMonth} · ${booking.timeRange}'),
        InfoRow(
          'Dibatalkan',
          '${refund.cancelledAt.dateLabel}, ${refund.cancelledAt.timeLabel}',
        ),
        const Divider(),
        InfoRow('Total dibayar', rupiah(booking.total)),
        if (fees) ...[
          InfoRow('Biaya layanan', '−${rupiah(booking.serviceFee)}'),
          InfoRow('Biaya aplikasi', '−${rupiah(booking.appFee)}'),
        ],
        const Divider(),
        InfoRow('Dikembalikan', rupiah(refund.amount), strong: true),
        const Divider(),
        if (account == null)
          const PanelNote('Penyewa belum mengisi rekening refund di aplikasi.')
        else ...[
          InfoRow('Bank', account.bank),
          InfoRow('Nomor rekening', account.number),
          InfoRow('Nama pemilik', account.owner),
        ],
        if (refund.problem case final problem?) PanelNote(problem),
        if (refund.sentAt case final at?)
          InfoRow('Dikirim', [at.dateLabel, ?refund.sentBy].join(' · ')),
        ...switch (refund.status) {
          RefundStatus.needsAccount => [
            PanelButton(
              'Ingatkan Penyewa',
              onPressed: edit(
                () => _act(
                  context,
                  'ingatkan',
                  'Penyewa diminta mengisi rekening refund',
                ),
              ),
            ),
          ],
          RefundStatus.waiting || RefundStatus.failed => [
            PanelButton(
              refund.status == RefundStatus.failed
                  ? 'Kirim Ulang'
                  : 'Proses Refund',
              onPressed: edit(() => _send(context)),
            ),
            PanelButton.outline(
              'Minta Perbaiki Rekening',
              onPressed: edit(
                () => _explain(
                  context,
                  'perbaiki',
                  title: 'Minta perbaiki rekening?',
                  text: 'Alasannya dikirim ke penyewa.',
                  confirm: 'Kirim',
                  hint: 'Contoh: Nomor rekeningnya nggak ditemukan.',
                  done: 'Penyewa diminta memperbaiki rekening',
                ),
              ),
            ),
          ],
          RefundStatus.sent => [
            PanelButton.outline(
              'Tandai Gagal Kirim',
              onPressed: edit(
                () => _explain(
                  context,
                  'gagal',
                  title: 'Refund ditolak bank?',
                  text:
                      'Refundnya pindah ke Gagal kirim dan bisa dikirim lagi.',
                  confirm: 'Tandai Gagal',
                  hint: 'Contoh: rekening tidak aktif',
                  done: 'Perubahan disimpan',
                ),
              ),
            ),
          ],
        },
        PanelButton.outline(
          'Lihat Booking',
          onPressed: () => context.open('/booking/${booking.code}'),
        ),
      ],
    );
  }
}
