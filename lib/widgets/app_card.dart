import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// Kartu putih dengan garis tepi.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.lineColor,
    this.padding = const EdgeInsets.all(AppSpace.lg),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? lineColor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: lineColor ?? colors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Kotak info berwarna aksen muda.
class InfoBox extends StatelessWidget {
  const InfoBox({
    super.key,
    required this.text,
    this.title,
    this.icon = 'info',
    this.iconColor,
    this.footer,
  });

  final String? title;
  final String text;
  final String icon;
  final Color? iconColor;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: title == null ? AppSpace.md : AppSpace.lg,
      ),
      decoration: BoxDecoration(
        color: colors.accentSubtle,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.md,
        children: [
          AppIcon(
            icon,
            size: title == null ? 20 : 24,
            color:
                iconColor ??
                (title == null ? colors.textSecondary : colors.textPrimary),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.xs,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: AppText.subtitle.copyWith(color: colors.textPrimary),
                  ),
                Text(
                  text,
                  style: AppText.caption.copyWith(color: colors.textSecondary),
                ),
                if (footer != null)
                  Text(
                    footer!,
                    style: AppText.caption.copyWith(color: colors.textPrimary),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Keterangan di kiri, nilainya di kanan.
class LabelValue extends StatelessWidget {
  const LabelValue(
    this.label,
    this.value, {
    super.key,
    this.labelStyle,
    this.valueStyle,
    this.valueColor,
  });

  final String label;
  final String value;
  final TextStyle? labelStyle;
  final TextStyle? valueStyle;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Kalau tidak muat sebaris, nilainya turun ke bawah.
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.lg,
        children: [
          Text(
            label,
            style: (labelStyle ?? AppText.caption).copyWith(
              color: labelStyle == null
                  ? colors.textSecondary
                  : colors.textPrimary,
            ),
          ),
          Text(
            value,
            style: (valueStyle ?? AppText.body).copyWith(
              color: valueColor ?? colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
