import 'package:material_ui/material_ui.dart';

import '../models/studio.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

class RatingLabel extends StatelessWidget {
  const RatingLabel(this.studio, {super.key, this.showCount = false});

  final Studio studio;
  final bool showCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.xs,
      children: [
        AppIcon('star', color: colors.textPrimary, size: 14),
        Text(
          studio.ratingLabel,
          style: AppText.label.copyWith(color: colors.textPrimary),
        ),
        if (showCount && studio.reviewCount > 0)
          Text(
            '(${studio.reviewCount})',
            style: AppText.caption.copyWith(color: colors.textSecondary),
          ),
      ],
    );
  }
}
