import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/studio.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
import '../data/panel_accounts.dart';
import '../data/panel_bookings.dart';
import '../widgets/booking_parts.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

class PayoutsPage extends StatefulWidget {
  const PayoutsPage({super.key});

  @override
  State<PayoutsPage> createState() => _PayoutsPageState();
}

class _PayoutsPageState extends State<PayoutsPage> {
  bool _history = false;
  String _week = payoutWeek;

  Future<void> _approve() async {
    final admin = context.admin;
    final percent = admin.commissionPercent;
    final ready = admin.payouts.where((p) => !p.held && !p.approved).toList();
    final held = admin.payouts.where((p) => p.held).map((p) => p.partner);
    final total = rupiah(ready.fold(0, (sum, p) => sum + p.net(percent)));
    var code = '';
    String? error;
    final confirmed = await showPanelDialog(
      context,
      title: 'Setujui pencairan $total?',
      text:
          'Dikirim ke ${ready.length} rekening mitra pada '
          '${payoutDate.longLabel}, setelah sesi terakhir selesai.'
          '${held.isEmpty ? '' : ' ${held.join(', ')} dilewati karena '
                    'rekeningnya belum cocok.'}',
      confirm: 'Setujui',
      canConfirm: () => code.length == 6,
      onConfirm: () {
        if (code == temporaryCode) return true;
        error = 'Kode salah atau sudah kedaluwarsa.';
        return false;
      },
      children: (_, update) => [
        SummaryBox([
          for (final p in ready) InfoRow(p.partner, rupiah(p.net(percent))),
          const Divider(),
          InfoRow('Total', total, strong: true),
        ]),
        PanelField(
          'Kode autentikator',
          hint: '6 digit',
          number: true,
          maxLength: 6,
          error: error,
          onChanged: (text) {
            code = text;
            error = null;
            update();
          },
        ),
      ],
    );
    if (!confirmed || !mounted) return;
    admin.act('Menyetujui pencairan $total', 'Pencairan', () {
      for (final payout in ready) {
        payout.approved = true;
      }
    });
    context.toast('Pencairan disetujui, dikirim besok');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final ready = admin.payouts.any((p) => !p.held && !p.approved);
    return PanelScaffold(
      title: 'Pencairan ke studio',
      area: PanelArea.money,
      children: [
        ToolRow(
          start: [
            FilterTabs(
              const {false: 'Cair berikutnya', true: 'Riwayat'},
              selected: _history,
              onSelected: (value) => setState(() => _history = value),
            ),
          ],
          end: [
            if (_history)
              CsvButton(
                'pencairan',
                rows: () => [
                  ['Periode sesi', 'Mitra', 'Dibayar', 'Dikirim', 'Oleh'],
                  for (final p in pastPayouts)
                    [p.week, p.partners, p.amount, p.sentAt.dateLabel, p.by],
                ],
              )
            else ...[
              PanelDropdown(
                [
                  for (final week in [
                    payoutWeek,
                    ...pastPayouts.map((p) => p.week),
                  ])
                    'Sesi $week',
                ],
                selected: 'Sesi $_week',
                onSelected: (value) =>
                    setState(() => _week = value.substring(5)),
              ),
              if (_week == payoutWeek)
                PanelButton(
                  'Setujui Pencairan',
                  onPressed: ready
                      ? context.ifCanEdit(PanelArea.money, _approve)
                      : null,
                ),
            ],
          ],
        ),
        if (_history)
          const _PastPayouts()
        else if (_week == payoutWeek)
          ..._next(admin)
        else
          _sent(pastPayouts.firstWhere((p) => p.week == _week)),
      ],
    );
  }

  Widget _sent(PastPayout past) => EmptyPanel(
    icon: 'check',
    title: 'Sesi ${past.week} sudah dikirim',
    text:
        '${rupiah(past.amount)} ke ${past.partners} mitra pada '
        '${past.sentAt.dateLabel}, diproses ${past.by}.',
    actions: [
      PanelButton.outline(
        'Lihat Riwayat',
        onPressed: () => setState(() => _history = true),
      ),
    ],
  );

  List<Widget> _next(AdminState admin) {
    final payouts = admin.payouts;
    final percent = admin.commissionPercent;
    int sum(int Function(Payout) value) =>
        payouts.fold(0, (total, payout) => total + value(payout));
    final held = payouts.where((p) => p.held).map((p) => p.partner).join(', ');
    return [
      StatCards([
        (
          'Sewa studio',
          rupiah(sum((p) => p.gross)),
          '${sum((p) => p.sessions)} sesi',
        ),
        (
          'Komisi Senada ($percent%)',
          rupiah(sum((p) => p.commission(percent))),
          'Atur di Aturan & Biaya',
        ),
        (
          'Dibayar ke studio',
          rupiah(sum((p) => p.net(percent))),
          '${payouts.length} mitra',
        ),
      ]),
      PanelTable(
        columns: const [
          PanelColumn('Mitra'),
          PanelColumn('Sesi', width: 60, end: true),
          PanelColumn('Sewa studio', width: 130, end: true),
          PanelColumn('Komisi', width: 120, end: true),
          PanelColumn('Dibayar', width: 130, end: true),
          PanelColumn('Rekening', width: 140),
          PanelColumn('Status', width: 130),
        ],
        rows: [
          for (final p in payouts)
            PanelRow([
              TwoLines(p.partner, p.detail),
              '${p.sessions}',
              rupiah(p.gross),
              '−${rupiah(p.commission(percent))}',
              PanelText(rupiah(p.net(percent)), strong: true),
              p.bank,
              p.held
                  ? const StatusDot('Cek rekening', StatusKind.failed)
                  : p.approved
                  ? const StatusDot('Disetujui', StatusKind.success)
                  : const StatusDot('Siap', StatusKind.waiting),
            ], onTap: () => context.open('/studio/${p.slug}')),
        ],
      ),
      if (held.isNotEmpty)
        PanelNote(
          '$held belum memverifikasi rekening barunya, jadi pencairannya '
          'ditahan sampai datanya cocok.',
        ),
    ];
  }
}

class _PastPayouts extends StatelessWidget {
  const _PastPayouts();

  @override
  Widget build(BuildContext context) => PanelTable(
    columns: const [
      PanelColumn('Periode sesi'),
      PanelColumn('Mitra', width: 80, end: true),
      PanelColumn('Dibayar', width: 140, end: true),
      PanelColumn('Dikirim', width: 130),
      PanelColumn('Diproses oleh', width: 150),
      PanelColumn('Status', width: 120),
    ],
    rows: [
      for (final p in pastPayouts)
        PanelRow([
          p.week,
          '${p.partners}',
          rupiah(p.amount),
          p.sentAt.dateLabel,
          p.by,
          const StatusDot('Terkirim', StatusKind.success),
        ]),
    ],
  );
}
