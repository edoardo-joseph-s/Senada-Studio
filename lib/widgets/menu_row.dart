import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// Baris menu dengan ikon di kiri dan panah di kanan.
class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.detail,
    this.showArrow = true,
  });

  final String icon;
  final String label;
  final String? detail;
  final VoidCallback onTap;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
        child: Row(
          spacing: AppSpace.md,
          children: [
            AppIcon(icon, color: colors.textPrimary),
            Expanded(
              child: Text(
                label,
                style: AppText.label.copyWith(color: colors.textPrimary),
              ),
            ),
            if (detail != null)
              Text(
                detail!,
                style: AppText.body.copyWith(color: colors.textSecondary),
              ),
            if (showArrow)
              AppIcon('chevron_right', color: colors.textSecondary),
          ],
        ),
      ),
    );
  }
}
