import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Kotak centang persetujuan dengan teks kecil.
class AgreeRow extends StatelessWidget {
  const AgreeRow(
    this.text, {
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
          child: Row(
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
              Expanded(
                child: Text(
                  text,
                  style: AppText.caption.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
