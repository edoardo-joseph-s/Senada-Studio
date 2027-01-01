import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.icon,
  });

  final String label;

  /// `null` berarti tidak bisa dipilih.
  final VoidCallback? onTap;
  final bool selected;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final Color fill, line, text;
    if (onTap == null) {
      (fill, line, text) = (
        colors.surface,
        colors.surface,
        colors.textSecondary,
      );
    } else if (selected) {
      (fill, line, text) = (
        colors.accentSubtle,
        colors.accent,
        colors.accentText,
      );
    } else {
      (fill, line, text) = (
        colors.background,
        colors.borderStrong,
        colors.textPrimary,
      );
    }
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: Material(
        color: fill,
        shape: StadiumBorder(side: BorderSide(color: line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpace.xs,
              children: [
                if (icon != null) AppIcon(icon!, color: text, size: 14),
                Text(label, style: AppText.caption.copyWith(color: text)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Baris yang bisa digeser ke samping.
class HorizontalList extends StatelessWidget {
  const HorizontalList({
    super.key,
    required this.children,
    this.gap = AppSpace.md,
  });

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: gap,
        children: children,
      ),
    );
  }
}
