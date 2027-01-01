import 'package:material_ui/material_ui.dart';

import '../models/studio.dart';
import '../theme/app_theme.dart';
import 'bookmark_button.dart';
import 'rating_label.dart';

/// Baris studio dengan foto kecil, untuk daftar vertikal.
class StudioRow extends StatelessWidget {
  const StudioRow({
    super.key,
    required this.studio,
    required this.saved,
    required this.onTap,
    required this.onToggleSaved,
  });

  final Studio studio;
  final bool saved;
  final VoidCallback onTap;
  final VoidCallback onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.tag),
              child: Image.asset(
                studio.photo,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.xxs,
                children: [
                  Text(
                    studio.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(color: colors.textPrimary),
                  ),
                  Text(
                    '${studio.room} · ${studio.area} · ${studio.distanceLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  Wrap(
                    spacing: AppSpace.md,
                    children: [
                      Text(
                        '${studio.priceLabel}/jam',
                        style: AppText.label.copyWith(color: colors.accent),
                      ),
                      RatingLabel(studio),
                    ],
                  ),
                ],
              ),
            ),
            BookmarkButton(
              saved: saved,
              onPressed: onToggleSaved,
              studioName: studio.name,
            ),
          ],
        ),
      ),
    );
  }
}
