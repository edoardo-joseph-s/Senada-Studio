import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

enum AppButtonStyle { primary, outline, text }

/// Tombol [height] px. `onPressed: null` menampilkan gaya nonaktif.
class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.style = AppButtonStyle.primary,
    this.icon,
    this.iconSize = 16,
    this.padding = AppSpace.lg,
    this.height = 48,
  });

  const AppButton.outline(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon,
    this.iconSize = 16,
    this.padding = AppSpace.lg,
    this.height = 48,
  }) : style = AppButtonStyle.outline;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonStyle style;
  final String? icon;
  final double iconSize;
  final double padding;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null;
    final primary = style == AppButtonStyle.primary;
    final foreground = !enabled
        ? colors.textDisabled
        // Latar halaman: putih di mode terang, gelap di atas aksen mode gelap.
        : (primary ? colors.background : colors.textPrimary);
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: switch (style) {
          AppButtonStyle.primary => enabled ? colors.accent : colors.disabled,
          AppButtonStyle.outline => colors.background,
          AppButtonStyle.text => Colors.transparent,
        },
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          side: style == AppButtonStyle.outline
              ? BorderSide(color: colors.borderStrong)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: padding,
                vertical: AppSpace.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpace.sm,
                children: [
                  if (icon != null)
                    AppIcon(icon!, color: foreground, size: iconSize),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppText.label.copyWith(color: foreground),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ikon dengan area sentuh 44px. [circled] memberi lingkaran berbingkai.
class AppIconButton extends StatelessWidget {
  const AppIconButton(
    this.icon, {
    super.key,
    required this.label,
    required this.onPressed,
    this.circled = false,
  });

  final String icon;
  final String label;
  final VoidCallback? onPressed;
  final bool circled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      button: true,
      label: label,
      child: Material(
        color: circled ? colors.background : Colors.transparent,
        shape: CircleBorder(
          side: circled
              ? BorderSide(color: colors.borderStrong)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 44,
            child: Center(child: AppIcon(icon, color: colors.textPrimary)),
          ),
        ),
      ),
    );
  }
}
