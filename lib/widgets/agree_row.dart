import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Kotak centang persetujuan dengan teks kecil. [inline] untuk di dalam baris
/// form panel: tanpa jarak atas-bawah dan teksnya seukuran teks panel.
class AgreeRow extends StatelessWidget {
  const AgreeRow(
    this.text, {
    super.key,
    required this.value,
    required this.onChanged,
    this.inline = false,
  });

  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: inline ? 0 : AppSpace.md),
          child: Row(
            mainAxisSize: inline ? MainAxisSize.min : MainAxisSize.max,
            spacing: AppSpace.md,
            children: [
              SizedBox.square(
                dimension: 20,
                child: Checkbox(
                  value: value,
                  onChanged: (value) => onChanged(value!),
                  activeColor: colors.accent,
                  checkColor: colors.background,
                  side: BorderSide(color: colors.borderStrong),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpace.xs),
                  ),
                ),
              ),
              Flexible(
                child: Text(
                  text,
                  style: (inline ? AppText.table : AppText.caption).copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
