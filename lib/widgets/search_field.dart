import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_button.dart';
import 'app_icon.dart';

/// Kolom cari 48px. Kalau [onTap] diisi, kolomnya jadi tombol.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    this.text,
    this.hint = 'Cari studio atau area',
    this.onTap,
    this.onFilter,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
  });

  final String? text;
  final String hint;
  final VoidCallback? onTap;
  final VoidCallback? onFilter;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hintStyle = AppText.body.copyWith(color: colors.textMuted);
    final textStyle = AppText.body.copyWith(color: colors.textPrimary);
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppRadius.field),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.only(
              left: AppSpace.lg,
              right: AppSpace.xs,
            ),
            child: Row(
              spacing: AppSpace.sm,
              children: [
                AppIcon('search', color: colors.textPrimary),
                Expanded(
                  child: onTap != null
                      ? Text(
                          text ?? hint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text == null ? hintStyle : textStyle,
                        )
                      : TextField(
                          autofocus: autofocus,
                          onChanged: onChanged,
                          onSubmitted: onSubmitted,
                          textInputAction: TextInputAction.search,
                          style: textStyle,
                          cursorColor: colors.accent,
                          decoration: InputDecoration.collapsed(
                            hintText: hint,
                            hintStyle: hintStyle,
                          ),
                        ),
                ),
                if (onFilter != null)
                  AppIconButton('filter', label: 'Filter', onPressed: onFilter),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Header dengan tombol kembali dan kolom cari.
class SearchHeader extends StatelessWidget {
  const SearchHeader(this.field, {super.key});

  final SearchField field;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.screen,
        vertical: AppSpace.sm,
      ),
      child: Row(
        spacing: AppSpace.xs,
        children: [
          AppIconButton(
            'arrow_left',
            label: 'Kembali',
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(child: field),
        ],
      ),
    );
  }
}
