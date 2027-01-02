import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/studio.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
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

  Future<void> _approve() async {
    final admin = context.admin;
    final ready = admin.payouts.where((p) => p.ready).toList();
    final held = admin.payouts.where((p) => p.held).map((p) => p.studio);
    final total = rupiah(ready.fold(0, (sum, p) => sum + p.net));
    var password = '';
    final confirmed = await showPanelDialog(
      context,
      title: 'Setujui pencairan $total?',
      text:
          'Setelah disetujui, transfer ke ${ready.length} rekening mitra. '
          'Nomor lengkapnya ada di Riwayat.'
          '${held.isEmpty ? '' : ' ${held.join(', ')} dilewati karena '
                    'rekeningnya belum cocok.'}',
      confirm: 'Setujui',
      canConfirm: () => password.isNotEmpty,
      children: (_, update) => [
        SummaryBox([
          for (final p in ready) InfoRow(p.studio, rupiah(p.net)),
          const Divider(),
          InfoRow('Total', total, strong: true),
        ]),
        PanelField(
          'Kata sandi kamu',
          obscure: true,
          onChanged: (text) {
            password = text;
            update();
          },
        ),
      ],
    );
    if (!confirmed || !mounted) return;
    var failed = <String>[];
    final sent = await context.attempt(() async {
      await admin.login.confirmPassword(password);
      final results = await admin.act(
        'POST',
        '/pencairan',
        const {'bookings', 'pencairan'},
        {
          // Jumlahnya ikut dikirim supaya yang disetujui sama dengan di layar.
          'studio': [
            for (final p in ready) {'studioId': p.studioId, 'dibayar': p.net},
          ],
        },
      );
      failed = [
        for (final result in results)
          if (result['error'] case final String error)
            '${ready.firstWhere((p) => p.studioId == result['studioId']).studio}'
                ': $error',
      ];
    });
    if (!sent || !mounted) return;
    if (failed.isNotEmpty) {
      await showPanelDialog(
        context,
        title: 'Ada yang belum disetujui',
        cancel: 'Tutup',
        children: (_, _) => [for (final text in failed) PanelText(text)],
      );
    } else {
      context.toast('Pencairan disetujui');
    }
    if (mounted) setState(() => _history = true);
  }

  Future<void> _open(PastPayout p) async {
    final admin = context.admin;
    final canEdit = admin.access(PanelArea.money) == PanelAccess.edit;
    var reason = '';
    final confirmed = await showPanelDialog(
      context,
      title: p.studio,
      text: 'Sesi ${p.week}',
      confirm: !canEdit
          ? null
          : p.failed
          ? 'Kirim Ulang'
          : 'Tandai Gagal Kirim',
      cancel: 'Tutup',
      canConfirm: () => p.failed || reason.trim().isNotEmpty,
      children: (_, update) => [
        SummaryBox([
          InfoRow('Dibayar', rupiah(p.amount), strong: true),
          InfoRow('Rekening', '${p.bank.split(' ').first} · ${p.number}'),
          InfoRow('Nama pemilik', p.owner),
          InfoRow('Disetujui', '${p.sentAt.dateLabel} · ${p.by}'),
          if (p.problem case final problem?) InfoRow('Masalah', problem),
        ]),
        if (canEdit && !p.failed)
          PanelField(
            'Ditolak bank? Tulis alasannya',
            hint: 'Contoh: rekening tidak aktif',
            maxLength: 200,
            onChanged: (text) {
              reason = text;
              update();
            },
          ),
        if (canEdit && p.failed)
          const PanelNote(
            'Kirim ulang memakai rekening studio yang terakhir disetujui.',
          ),
      ],
    );
    if (!confirmed || !mounted) return;
    final ok = await context.attempt(
      () => admin.act(
        'POST',
        '/pencairan/${p.id}',
        const {'pencairan'},
        {'aksi': p.failed ? 'kirim_ulang' : 'gagal', 'alasan': reason.trim()},
      ),
    );
    if (ok && mounted) context.toast('Perubahan disimpan');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final ready = admin.payouts.any((p) => p.ready);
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
                  for (final p in admin.pastPayouts)
                    [p.week, p.studio, p.amount, p.sentAt.dateLabel, p.by],
                ],
              )
            else
              PanelButton(
                'Setujui Pencairan',
                onPressed: ready
                    ? context.ifCanEdit(PanelArea.money, _approve)
                    : null,
              ),
          ],
        ),
        if (_history) _past(admin.pastPayouts) else ..._next(admin),
      ],
    );
  }

  List<Widget> _next(AdminState admin) {
    final payouts = admin.payouts;
    if (payouts.isEmpty) {
      return const [
        EmptyPanel(
          icon: 'payment',
          title: 'Belum ada yang perlu dicairkan',
          text: 'Sewa dari sesi minggu lalu muncul di sini tiap Senin.',
        ),
      ];
    }
    int sum(int Function(Payout) value) =>
        payouts.fold(0, (total, payout) => total + value(payout));
    final held = payouts.where((p) => p.held).map((p) => p.studio).join(', ');
    return [
      StatCards([
        (
          'Sewa studio',
          rupiah(sum((p) => p.gross)),
          '${sum((p) => p.sessions)} sesi, ${admin.payoutWeek}',
        ),
        (
          'Komisi Senada',
          rupiah(sum((p) => p.commission)),
          'Atur di Aturan & Biaya',
        ),
        (
          'Dibayar ke studio',
          rupiah(sum((p) => p.net)),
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
              p.deduction == 0
                  ? PanelText(p.studio, strong: true)
                  : TwoLines(p.studio, 'Potongan ${rupiah(p.deduction)}'),
              '${p.sessions}',
              rupiah(p.gross),
              '−${rupiah(p.commission)}',
              PanelText(rupiah(p.net), strong: true),
              p.bank,
              p.held
                  ? const StatusDot('Cek rekening', StatusKind.failed)
                  : p.nothing
                  ? const StatusDot('Nihil', StatusKind.neutral)
                  : const StatusDot('Siap', StatusKind.waiting),
            ], onTap: () => context.open('/studio/${p.studioId}')),
        ],
      ),
      if (held.isNotEmpty)
        PanelNote(
          'Rekening $held belum ada atau belum cocok, jadi pencairannya '
          'ditahan.',
        ),
    ];
  }

  Widget _past(List<PastPayout> payouts) => payouts.isEmpty
      ? const EmptyPanel(
          icon: 'payment',
          title: 'Belum ada pencairan',
          text: 'Yang sudah disetujui muncul di sini.',
        )
      : PanelTable(
          pageSize: 10,
          columns: const [
            PanelColumn('Periode sesi', width: 150),
            PanelColumn('Mitra'),
            PanelColumn('Dibayar', width: 130, end: true),
            PanelColumn('Disetujui', width: 120),
            PanelColumn('Diproses oleh', width: 140),
            PanelColumn('Status', width: 120),
          ],
          rows: [
            for (final p in payouts)
              PanelRow([
                p.week,
                PanelText(p.studio, strong: true),
                rupiah(p.amount),
                p.sentAt.dateLabel,
                p.by,
                p.failed
                    ? const StatusDot('Gagal kirim', StatusKind.failed)
                    : const StatusDot('Terkirim', StatusKind.success),
              ], onTap: () => _open(p)),
          ],
        );
}
