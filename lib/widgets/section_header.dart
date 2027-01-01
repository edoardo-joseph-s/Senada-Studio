import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.onAction,
    this.action = 'Lihat semua',
    this.showArrow = false,
  });

  final String title;
  final String action;

  /// Tanpa ini, judulnya tampil sendiri.
  final VoidCallback? onAction;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
      child: Row(
        spacing: AppSpace.sm,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: AppText.title.copyWith(color: colors.textPrimary),
              ),
            ),
          ),
          if (onAction != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(AppSpace.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  spacing: AppSpace.xs,
                  children: [
                    Text(
                      action,
                      style: AppText.caption.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    if (showArrow)
                      AppIcon(
                        'arrow_up_right',
                        color: colors.textPrimary,
                        size: 16,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
