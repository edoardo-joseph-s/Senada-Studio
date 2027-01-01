import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Daftar pilihan tunggal dengan tombol bulat.
class ChoiceList extends StatelessWidget {
  const ChoiceList({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final option in options)
          Semantics(
            inMutuallyExclusiveGroup: true,
            checked: option == selected,
            child: InkWell(
              onTap: () => onChanged(option),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  spacing: AppSpace.md,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: option == selected
                              ? colors.textPrimary
                              : colors.borderStrong,
                        ),
                      ),
                      child: option == selected
                          ? CircleAvatar(
                              radius: 5,
                              backgroundColor: colors.accent,
                            )
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        option,
                        style: AppText.body.copyWith(color: colors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
