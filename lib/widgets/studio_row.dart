import 'package:material_ui/material_ui.dart';

import '../models/studio.dart';
import '../pages/navigation.dart';
import '../theme/app_theme.dart';
import 'bookmark_button.dart';
import 'rating_label.dart';
import 'review_card.dart';

/// Baris studio dengan foto kecil, untuk daftar vertikal.
class StudioRow extends StatelessWidget {
  const StudioRow(this.studio, {super.key, this.subtitle});

  final Studio studio;

  /// Pengganti keterangan ruangan, area, dan jarak.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: () => context.openStudio(studio),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
        child: Row(
          children: [
            Opacity(
              opacity: studio.isClosed ? 0.5 : 1,
              child: PhotoThumb(studio.photo),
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
                    subtitle ??
                        [
                          studio.room,
                          studio.area,
                          ?studio.distanceLabel,
                        ].join(' · '),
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
                        studio.isClosed
                            ? 'Sedang tidak tersedia'
                            : '${studio.priceLabel}/jam',
                        style: AppText.label.copyWith(color: colors.accent),
                      ),
                      RatingLabel(studio),
                    ],
                  ),
                ],
              ),
            ),
            BookmarkButton(studio),
          ],
        ),
      ),
    );
  }
}
