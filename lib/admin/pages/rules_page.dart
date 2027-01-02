import 'package:material_ui/material_ui.dart';

import '../../models/studio.dart';
import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../../widgets/switch_row.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_support.dart';
import '../widgets/members.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';

class RulesPage extends StatefulWidget {
  const RulesPage({super.key});

  @override
  State<RulesPage> createState() => _RulesPageState();
}

class _RulesPageState extends State<RulesPage> {
  PanelRules? _edited;
  PanelRules get _draft => _edited ??= PanelRules.from(context.admin.rules!);

  static String _format(String name, int value) =>
      PanelRules.isPercent(name) ? '$value%' : rupiah(value);

  /// Kolom yang kosong disimpan sebagai -1.
  static String? _error(String name, int value) => value < 0
      ? 'Wajib diisi.'
      : value > PanelRules.max(name)
      ? 'Paling banyak ${_format(name, PanelRules.max(name))}.'
      : null;

  List<(String, String)> _changes() {
    final old = context.admin.rules!;
    return [
      for (final MapEntry(key: name, :value) in _draft.numbers.entries)
        if (value != old.numbers[name])
          (
            name,
            '${_format(name, old.numbers[name]!)} → ${_format(name, value)}',
          ),
      for (final MapEntry(key: name, :value) in _draft.choices.entries)
        if (value != old.choices[name])
          (
            name,
            '${PanelRules.label(name, old.choices[name]!)} → '
                '${PanelRules.label(name, value)}',
          ),
      if (_draft.sameDayRefund != old.sameDayRefund)
        (
          'Refund hari yang sama',
          _draft.sameDayRefund ? 'Mati → Nyala' : 'Nyala → Mati',
        ),
    ];
  }

  Future<void> _save() async {
    final admin = context.admin;
    final changes = _changes();
    final draft = _draft;
    final confirmed = await showPanelDialog(
      context,
      title: 'Simpan aturan baru?',
      text:
          'Harga di aplikasi langsung berubah. Booking yang sudah dibuat '
          'tetap pakai aturan lama.',
      confirm: 'Simpan',
      cancel: 'Cek Lagi',
      children: (_, _) => [
        SummaryBox([
          for (final (name, change) in changes) InfoRow(name, change),
          const InfoRow('Berlaku mulai', 'Sekarang'),
        ]),
      ],
    );
    if (!confirmed || !mounted) return;
    final saved = await context.attempt(
      () => admin.act('PUT', '/aturan', const {'konten'}, draft.json),
    );
    if (!saved || !mounted) return;
    setState(() => _edited = null);
    context.toast('Perubahan disimpan');
  }

  @override
  Widget build(BuildContext context) {
    if (context.admin.rules == null) {
      return const PanelScaffold(
        title: 'Aturan & Biaya',
        area: PanelArea.rules,
        children: [],
      );
    }
    final numbers = _draft.numbers;
    final valid = numbers.entries.every((e) => _error(e.key, e.value) == null);
    Widget number(String name) => PanelField(
      name,
      text: '${numbers[name]}',
      hint: '0',
      number: true,
      maxLength: 6,
      help: _error(name, numbers[name]!) == null
          ? _format(name, numbers[name]!)
          : null,
      error: _error(name, numbers[name]!),
      onChanged: (text) =>
          setState(() => numbers[name] = int.tryParse(text) ?? -1),
    );
    Widget choice(String name) {
      final options = _draft.optionsOf(name);
      return PanelSelect(
        name,
        options.keys.toList(),
        selected: PanelRules.label(name, _draft.choices[name]!),
        onSelected: (label) =>
            setState(() => _draft.choices[name] = options[label]!),
      );
    }

    final hours = _draft.choices[PanelRules.session]!;
    final rent = 150000 * hours;
    final price = _draft.priceOf(rent);
    return PanelScaffold(
      title: 'Aturan & Biaya',
      area: PanelArea.rules,
      children: [
        TwoColumns(
          main: [
            PanelCard(
              title: 'Biaya per booking',
              text: 'Berlaku untuk booking baru saja',
              children: [
                FieldPair(
                  number(PanelRules.serviceFee),
                  number(PanelRules.appFee),
                ),
                FieldPair(
                  number(PanelRules.tax),
                  number(PanelRules.commission),
                ),
              ],
            ),
            PanelCard(
              title: 'Pembayaran dan jadwal',
              children: [
                FieldPair(choice('Batas bayar QRIS'), choice('Lama satu sesi')),
                FieldPair(
                  choice('Batas ubah atau batal'),
                  choice('Batas telat'),
                ),
                choice('Paling jauh bisa dipesan'),
                SettingRow(
                  'Refund untuk booking hari yang sama',
                  'Kalau mati, booking hari ini nggak bisa dibatalkan setelah '
                      'dibayar',
                  AppSwitch(
                    label: 'Refund untuk booking hari yang sama',
                    value: _draft.sameDayRefund,
                    onChanged: (on) =>
                        setState(() => _draft.sameDayRefund = on),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: PanelButton(
                'Simpan Perubahan',
                onPressed: valid && _changes().isNotEmpty ? _save : null,
              ),
            ),
          ],
          side: [
            PanelCard(
              title: 'Contoh hitungan',
              text: 'Satu sesi, $hours jam',
              spacing: AppSpace.md,
              children: [
                Row(
                  spacing: AppSpace.lg,
                  children: [
                    Expanded(
                      child: PanelText(
                        'Sewa studio ($hours jam × Rp150.000)',
                        muted: true,
                      ),
                    ),
                    PanelText(rupiah(rent)),
                  ],
                ),
                for (final fee in PanelRules.fees)
                  InfoRow(fee, rupiah(_draft.safe(fee))),
                InfoRow(
                  'PPN (${_draft.safe(PanelRules.tax)}%)',
                  rupiah(price.tax),
                ),
                const Divider(),
                InfoRow('Total dibayar', rupiah(price.total), strong: true),
                const Divider(),
                InfoRow(
                  'Komisi (${_draft.safe(PanelRules.commission)}%)',
                  '−${rupiah(price.commission)}',
                ),
                InfoRow('Diterima studio', rupiah(rent - price.commission)),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
