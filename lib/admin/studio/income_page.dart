import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
import '../data/panel_bookings.dart';
import '../data/panel_partners.dart';
import '../pages/banners_page.dart' show requiredError;
import '../widgets/booking_parts.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

class AccountFields extends StatelessWidget {
  const AccountFields(
    this.draft, {
    super.key,
    required this.tried,
    required this.onChanged,
    this.paired = false,
  });

  final AccountDraft draft;

  /// Kesalahan baru muncul setelah tombolnya ditekan.
  final bool tried;
  final VoidCallback onChanged;

  /// Bank dan nomornya sebaris.
  final bool paired;

  @override
  Widget build(BuildContext context) {
    final bank = PanelSelect(
      'Bank',
      AccountDraft.banks,
      selected: draft.bank,
      error: tried ? draft.bankProblem : null,
      onSelected: (bank) {
        draft.bank = bank;
        onChanged();
      },
    );
    final number = PanelField(
      'Nomor rekening',
      text: draft.number,
      hint: 'Ketik nomor rekening',
      number: true,
      maxLength: 20,
      error: tried ? draft.numberProblem : null,
      onChanged: (text) {
        draft.number = text;
        onChanged();
      },
    );
    return Column(
      spacing: AppSpace.lg,
      children: [
        if (paired) FieldPair(bank, number) else ...[bank, number],
        PanelField(
          'Nama pemilik',
          text: draft.owner,
          hint: 'Sama persis dengan di rekening',
          error: requiredError(tried, draft.owner),
          onChanged: (text) {
            draft.owner = text;
            onChanged();
          },
        ),
      ],
    );
  }
}

Future<void> changeAccount(BuildContext context) async {
  final admin = context.admin;
  final draft = AccountDraft();
  var password = '';
  var tried = false;
  final confirmed = await showPanelDialog(
    context,
    title: 'Ganti rekening',
    text:
        'Pencairan ditahan sampai rekening baru diverifikasi, biasanya 1 hari '
        'kerja.',
    confirm: 'Kirim untuk Dicek',
    onConfirm: () {
      tried = true;
      return draft.valid && password.isNotEmpty;
    },
    children: (_, update) => [
      AccountFields(draft, tried: tried, onChanged: update),
      PanelField(
        'Kata sandi kamu',
        obscure: true,
        error: requiredError(tried, password),
        onChanged: (text) {
          password = text;
          update();
        },
      ),
    ],
  );
  if (!confirmed || !context.mounted) return;
  if (await context.attempt(() => admin.submitAccount(draft, password)) &&
      context.mounted) {
    context.toast('Rekening dikirim untuk dicek');
  }
}

/// Sewa, komisi, dan pencairan studio yang sedang dibuka.
class IncomePage extends StatefulWidget {
  const IncomePage({super.key});

  @override
  State<IncomePage> createState() => _IncomePageState();
}

class _IncomePageState extends State<IncomePage> {
  DateTime? _month;

  Future<void> _detail(StudioWeek week) async {
    final rows = [
      ('Sesi', week.label),
      (
        week.status == 'terkirim' ? 'Dikirim mulai' : 'Dikirim paling cepat',
        week.paidOn.dateLabel,
      ),
      for (final MapEntry(key: type, value: (count, rent))
          in week.sessions.entries)
        ('Sesi $type', '$count · ${rupiah(rent)}'),
      ('Komisi Senada', '−${rupiah(week.commission)}'),
      ('Diterima', rupiah(week.net)),
    ];
    final download = await showPanelDialog(
      context,
      title: 'Rincian pencairan',
      confirm: 'Unduh Rincian',
      cancel: 'Tutup',
      children: (_, _) => [
        for (final (label, value) in rows)
          InfoRow(label, value, strong: label == 'Diterima'),
      ],
    );
    if (!download || !mounted) return;
    downloadCsv(context, 'pencairan-${dateKey(week.start)}', [
      for (final (label, value) in rows) [label, value],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    // Minggu dihitung ke bulan tempat hari Minggunya jatuh.
    final now = admin.now();
    final current = now.addDays(7 - now.weekday);
    final month = _month ?? DateTime(current.year, current.month);
    final months = [
      for (var i = 0; i < 12; i++) DateTime(current.year, current.month - i),
    ];
    final income = admin.income(month);
    if (income == null) {
      return const PanelScaffold(
        title: 'Pendapatan',
        area: PanelArea.income,
        children: [],
      );
    }
    final account = income.account;
    final weeks = income.weeks;
    final owner = admin.account!.role == PanelRole.owner;
    final change = PanelButton.outline(
      account == null ? 'Atur Rekening' : 'Ganti Rekening',
      onPressed: context.ifCanEdit(
        PanelArea.income,
        () => changeAccount(context),
      ),
    );
    final alert = switch (account?.status) {
      null || AccountStatus.ok => null,
      AccountStatus.checking => const PanelAlert(
        'Pencairan ditahan sementara',
        'Rekening baru lagi dicek tim Senada, biasanya 1 hari kerja. Uangmu '
            'aman dan dikirim setelah cocok.',
      ),
      AccountStatus.rejected => PanelAlert(
        'Rekening baru belum bisa dipakai',
        '${account?.problem ?? 'Datanya nggak cocok'}. Pencairan ditahan '
            'sampai rekeningnya cocok.',
        action: PanelButton(
          'Perbaiki Rekening',
          onPressed: context.ifCanEdit(
            PanelArea.income,
            () => changeAccount(context),
          ),
        ),
      ),
    };
    if (weeks.isEmpty && income.payouts.isEmpty && _month == null) {
      return PanelScaffold(
        title: 'Pendapatan',
        area: PanelArea.income,
        children: [
          ?alert,
          EmptyPanel(
            icon: 'wallet',
            title: 'Belum ada pendapatan',
            text:
                'Pencairan pertama dikirim hari Senin setelah sesi pertamamu '
                'selesai.',
            actions: [if (owner) change],
          ),
        ],
      );
    }
    final held = account?.status != AccountStatus.ok;
    final perRoom = weeks.firstOrNull?.rooms ?? const <String, int>{};
    return PanelScaffold(
      title: 'Pendapatan',
      area: PanelArea.income,
      children: [
        ?alert,
        ToolRow(
          start: [
            PanelDropdown(
              [for (final month in months) month.monthLongLabel],
              selected: month.monthLongLabel,
              onSelected: (value) => setState(
                () => _month = months.firstWhere(
                  (month) => month.monthLongLabel == value,
                ),
              ),
            ),
          ],
          end: [
            CsvButton(
              'pendapatan-${dateKey(month).substring(0, 7)}',
              label: 'Unduh Laporan',
              rows: () => [
                ['Periode sesi', 'Sewa', 'Komisi', 'Diterima'],
                for (final week in weeks)
                  [week.label, week.gross, week.commission, week.net],
              ],
            ),
          ],
        ),
        StatCards([
          ('Sewa bulan ini', rupiah(income.gross), '${weeks.length} minggu'),
          (
            'Komisi Senada',
            '−${rupiah(income.commission)}',
            'Dipotong otomatis',
          ),
          (
            'Pencairan berikutnya',
            rupiah(income.nextAmount),
            held
                ? 'Ditahan sampai rekeningnya cocok'
                : '${income.nextSessions} sesi, paling cepat '
                      '${income.nextDate.dayMonth}',
          ),
        ]),
        TwoColumns(
          main: [
            if (weeks.isEmpty)
              const PanelText('Belum ada sesi di bulan ini.', muted: true),
            if (weeks.isNotEmpty)
              PanelCard(
                title: 'Sewa per minggu',
                text: 'Minggu yang dimulai tanggal',
                children: [
                  BarChart([
                    for (final week in weeks.reversed)
                      (
                        week.start.dayMonth,
                        '${(week.gross / 1e6).toStringAsFixed(1).replaceAll('.', ',')} jt',
                        week.gross,
                      ),
                  ]),
                ],
              ),
            PanelTable(
              columns: const [
                PanelColumn('Periode sesi'),
                PanelColumn('Sewa', width: 120, end: true),
                PanelColumn('Diterima', width: 120, end: true),
                PanelColumn('Status', width: 120),
              ],
              rows: [
                for (final week in weeks)
                  PanelRow([
                    week.label,
                    rupiah(week.gross),
                    rupiah(week.net),
                    switch (week.status) {
                      'terkirim' => const StatusDot(
                        'Terkirim',
                        StatusKind.success,
                      ),
                      'menunggu' => const StatusDot(
                        'Menunggu',
                        StatusKind.waiting,
                      ),
                      'gagal' => const StatusDot(
                        'Gagal kirim',
                        StatusKind.failed,
                      ),
                      _ => const StatusDot('Ditahan', StatusKind.failed),
                    },
                  ], onTap: () => _detail(week)),
              ],
            ),
          ],
          side: [
            PanelCard(
              title: 'Rekening pencairan',
              trailing: switch (account?.status) {
                null => const StatusDot('Belum diisi', StatusKind.neutral),
                AccountStatus.ok => const StatusDot(
                  'Cocok',
                  StatusKind.success,
                ),
                AccountStatus.checking => const StatusDot(
                  'Sedang dicek',
                  StatusKind.waiting,
                ),
                AccountStatus.rejected => const StatusDot(
                  'Ditolak',
                  StatusKind.failed,
                ),
              },
              spacing: AppSpace.md,
              children: [
                if (account != null) ...[
                  InfoRow('Bank', account.label),
                  InfoRow('Atas nama', account.owner),
                ],
                if (owner) change,
              ],
            ),
            if (perRoom.isNotEmpty)
              PanelCard(
                title: 'Per room minggu terakhir',
                spacing: AppSpace.md,
                children: [
                  for (final MapEntry(key: room, value: count)
                      in perRoom.entries)
                    InfoRow(room, '$count sesi'),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
