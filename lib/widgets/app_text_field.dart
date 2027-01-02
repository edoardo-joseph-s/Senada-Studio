import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// Kolom isian dengan label di atas. [onTap] membuatnya jadi tombol, mis.
/// untuk memilih bank.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.label,
    this.optional = false,
    required this.hint,
    this.controller,
    this.value,
    this.icon,
    this.trailingIcon,
    this.trailing,
    this.help,
    this.lines = 1,
    this.maxLength,
    this.onChanged,
    this.onTap,
    this.keyboardType,
    this.filled = true,
    this.radius,
    this.error,
    this.obscure = false,
    this.onSubmitted,
  });

  final String? label;
  final bool optional;
  final String hint;
  final TextEditingController? controller;

  /// Nilai yang tampil kalau kolomnya berupa tombol.
  final String? value;
  final String? icon;
  final String? trailingIcon;

  /// Tombol di ujung kanan kolom.
  final Widget? trailing;
  final String? help;
  final int lines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final TextInputType? keyboardType;
  final bool filled;
  final double? radius;

  /// Pesan kesalahan di bawah kolom, sekaligus membuat garisnya merah.
  final String? error;
  final bool obscure;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    final textStyle = AppText.body.copyWith(color: colors.textPrimary);
    final hintStyle = AppText.body.copyWith(color: colors.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        if (label != null)
          Row(
            spacing: AppSpace.sm,
            children: [
              Expanded(
                child: Text(
                  label!,
                  style: (optional ? AppText.subtitle : AppText.label).copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              if (optional) Text('Opsional', style: caption),
            ],
          ),
        Semantics(
          button: onTap != null,
          label: label,
          child: Material(
            color: filled ? colors.surface : colors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                radius ??
                    (filled && icon == null && lines == 1
                        ? AppRadius.control
                        : AppRadius.field),
              ),
              side: BorderSide(
                color: error != null
                    ? colors.error
                    : (filled ? colors.border : colors.borderStrong),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpace.lg,
                  vertical: filled ? AppSpace.md : AppSpace.lg,
                ),
                child: Row(
                  spacing: AppSpace.md,
                  children: [
                    if (icon != null) AppIcon(icon!, color: colors.textPrimary),
                    Expanded(
                      child: onTap != null
                          ? Text(
                              value ?? hint,
                              style: value == null ? hintStyle : textStyle,
                            )
                          : TextField(
                              controller: controller,
                              onChanged: onChanged,
                              onSubmitted: onSubmitted,
                              obscureText: obscure,
                              minLines: lines,
                              maxLines: lines,
                              maxLength: maxLength,
                              keyboardType: keyboardType,
                              inputFormatters: [
                                if (keyboardType == TextInputType.number)
                                  FilteringTextInputFormatter.digitsOnly,
                              ],
                              style: textStyle,
                              cursorColor: colors.accent,
                              // Hitungan huruf ditampilkan di bawah kolom.
                              buildCounter: (
                                _, {
                                required currentLength,
                                required isFocused,
                                maxLength,
                              }) => null,
                              decoration: InputDecoration.collapsed(
                                hintText: hint,
                                hintStyle: hintStyle,
                              ),
                            ),
                    ),
                    if (trailingIcon != null)
                      AppIcon(
                        trailingIcon!,
                        color: colors.textSecondary,
                        size: 20,
                      ),
                    ?trailing,
                  ],
                ),
              ),
            ),
          ),
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(error!, style: caption.copyWith(color: colors.error)),
          ),
        if (help != null) Text(help!, style: caption),
        if (maxLength != null && lines > 1)
          ValueListenableBuilder(
            valueListenable: controller!,
            builder: (_, value, _) => Text(
              '${value.text.characters.length}/$maxLength',
              textAlign: TextAlign.end,
              style: caption,
            ),
          ),
      ],
    );
  }
}
