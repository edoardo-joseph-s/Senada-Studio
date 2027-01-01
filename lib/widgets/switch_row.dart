import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Pengaturan dengan tombol geser.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.text,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
          child: Row(
            spacing: AppSpace.md,
            children: [
              Expanded(child: TitleText(title, text)),
              AppSwitch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  final bool value;

  /// `null` berarti tidak bisa diubah.
  final ValueChanged<bool>? onChanged;

  /// Nama untuk pembaca layar kalau tidak ada teks di sebelahnya.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: label,
      child: SizedBox(
        height: 44,
        child: Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: colors.accent,
          activeThumbColor: colors.background,
          inactiveTrackColor: colors.background,
          inactiveThumbColor: colors.textSecondary,
          trackOutlineColor: WidgetStatePropertyAll(
            value ? colors.accent : colors.borderStrong,
          ),
        ),
      ),
    );
  }
}

/// Judul tebal dengan keterangan kecil di bawahnya.
class TitleText extends StatelessWidget {
  const TitleText(this.title, this.text, {super.key});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.xs,
      children: [
        Text(title, style: AppText.label.copyWith(color: colors.textPrimary)),
        Text(
          text,
          style: AppText.caption.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}

/// Judul kecil di atas daftar yang dipisah garis.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup(this.title, this.rows, {super.key, this.bold = false});

  final String title;
  final List<Widget> rows;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: AppText.caption.copyWith(
            color: context.colors.textPrimary,
            fontWeight: bold ? FontWeight.w600 : null,
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        for (final (index, row) in rows.indexed) ...[
          if (index > 0) const Divider(),
          row,
        ],
      ],
    );
  }
}
