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

/// Rekening yang sedang diisi.
class AccountDraft {
  static const _choose = 'Pilih bank';
  static const banks = [_choose, 'BCA', 'BNI', 'BRI', 'Mandiri', 'BSI'];

  String bank = banks.first;
  String number = '';
  String owner = '';

  String? get bankProblem => bank == _choose ? 'Wajib diisi.' : null;
  String? get numberProblem => number.isEmpty
      ? 'Wajib diisi.'
      : RegExp(r'^\d{8,16}$').hasMatch(number)
      ? null
      : 'Nomor rekening 8–16 angka.';
  String? get ownerProblem => owner.trim().isEmpty ? 'Wajib diisi.' : null;
  bool get valid =>
      bankProblem == null && numberProblem == null && ownerProblem == null;

  /// `BCA •••• 4321`
  String get masked => '$bank •••• ${number.substring(number.length - 4)}';
}

class AccountFields extends StatelessWidget {
  const AccountFields(
    this.draft, {
    super.key,
    required this.tried,
    required this.onChanged,
  });

  final AccountDraft draft;

  /// Kesalahan baru muncul setelah tombolnya ditekan.
  final bool tried;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpace.lg,
    children: [
      PanelSelect(
        'Bank',
        AccountDraft.banks,
        selected: draft.bank,
        error: tried ? draft.bankProblem : null,
        onSelected: (bank) {
          draft.bank = bank;
          onChanged();
        },
      ),
      PanelField(
        'Nomor rekening',
        text: draft.number,
        hint: 'Ketik nomor rekening',
        number: true,
        maxLength: 16,
        error: tried ? draft.numberProblem : null,
        onChanged: (text) {
          draft.number = text;
          onChanged();
        },
      ),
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

Future<void> changeAccount(BuildContext context) async {
  final admin = context.admin;
  final draft = AccountDraft();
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
      return draft.valid;
    },
    children: (_, update) => [
      AccountFields(draft, tried: tried, onChanged: update),
    ],
  );
  if (!confirmed || !context.mounted) return;
  admin.submitAccount(draft.masked, draft.owner.trim());
  context.toast('Rekening dikirim untuk dicek');
}

/// Sewa, komisi, dan pencairan studio yang sedang dibuka.
class IncomePage extends StatelessWidget {
  const IncomePage({super.key});

  Future<void> _detail(
    BuildContext context,
    StudioWeek week, {
    required bool sent,
  }) async {
    final percent = context.admin.commissionPercent;
    final commission = week.gross * percent ~/ 100;
    final rows = [
      ('Sesi', week.label),
      (sent ? 'Dikirim' : 'Dikirim paling cepat', week.paidOn.dateLabel),
      for (final MapEntry(key: type, value: (count, rent))
          in week.sessions.entries)
        ('Sesi $type', '$count · ${rupiah(rent)}'),
      ('Komisi Senada ($percent%)', '−${rupiah(commission)}'),
      ('Diterima', rupiah(week.gross - commission)),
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
    if (!download || !context.mounted) return;
    downloadCsv(context, 'pencairan-${slugOf(week.label)}', [
      for (final (label, value) in rows) [label, value],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final studio = admin.studio;
    final account = studio.account;
    final weeks = admin.incomeWeeks;
    final percent = admin.commissionPercent;
    int net(StudioWeek week) => week.gross - week.gross * percent ~/ 100;
    final change = PanelButton.outline(
      weeks.isEmpty ? 'Atur Rekening' : 'Ganti Rekening',
      onPressed: context.ifCanEdit(
        PanelArea.income,
        () => changeAccount(context),
      ),
    );
    final alert = switch (account.status) {
      AccountStatus.ok => null,
      AccountStatus.checking => const PanelAlert(
        'Pencairan ditahan sementara',
        'Rekening baru lagi dicek tim Senada, biasanya 1 hari kerja. Uangmu '
            'aman dan dikirim setelah cocok.',
      ),
      AccountStatus.rejected => PanelAlert(
        'Rekening baru belum bisa dipakai',
        'Nama pemiliknya nggak cocok dengan nama usaha. Pencairan ditahan '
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
    if (weeks.isEmpty) {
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
            actions: [change],
          ),
        ],
      );
    }
    final latest = weeks.first;
    final gross = weeks.fold(0, (sum, week) => sum + week.gross);
    final held = account.status != AccountStatus.ok;
    final sessions = [
      for (var day = 0; day < 7; day++)
        ...admin.studioSessions(latest.start.addDays(day)),
    ];
    return PanelScaffold(
      title: 'Pendapatan',
      area: PanelArea.income,
      children: [
        ?alert,
        ToolRow(
          start: [PanelText(admin.now().monthLongLabel, strong: true)],
          end: [
            CsvButton(
              'pendapatan-${studio.slug}',
              label: 'Unduh Laporan',
              rows: () => [
                ['Periode sesi', 'Sewa', 'Komisi', 'Diterima'],
                for (final week in weeks)
                  [week.label, week.gross, week.gross - net(week), net(week)],
              ],
            ),
          ],
        ),
        StatCards([
          (
            'Sewa bulan ini',
            rupiah(gross),
            '${weeks.last.start.dayMonth}–${latest.end.dayMonth}, '
                '${weeks.length} minggu',
          ),
          (
            'Komisi Senada ($percent%)',
            '−${rupiah(gross * percent ~/ 100)}',
            'Dipotong otomatis',
          ),
          (
            'Pencairan berikutnya',
            rupiah(net(latest)),
            held
                ? 'Ditahan sampai rekeningnya cocok'
                : 'Sesi ${latest.label}, dikirim ${latest.paidOn.dayMonth}',
          ),
        ]),
        TwoColumns(
          main: [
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
                    rupiah(net(week)),
                    week != latest
                        ? const StatusDot('Terkirim', StatusKind.success)
                        : held
                        ? const StatusDot('Ditahan', StatusKind.failed)
                        : const StatusDot('Besok', StatusKind.waiting),
                  ], onTap: () => _detail(context, week, sent: week != latest)),
              ],
            ),
          ],
          side: [
            PanelCard(
              title: 'Rekening pencairan',
              trailing: switch (account.status) {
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
                InfoRow('Bank', account.label),
                InfoRow(
                  'Atas nama',
                  account.holder.isEmpty
                      ? studio.selfManaged
                            ? studio.manager
                            : studio.partner
                      : account.holder,
                ),
                change,
              ],
            ),
            PanelCard(
              title: 'Per room minggu ini',
              spacing: AppSpace.md,
              children: [
                for (final room in studio.rooms)
                  InfoRow(
                    '${room.name} (${room.type})',
                    '${sessions.where((b) => b.room == room.name).length} sesi',
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
