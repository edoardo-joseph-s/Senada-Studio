import 'package:material_ui/material_ui.dart';

import '../models/studio.dart';
import '../pages/navigation.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';
import 'bookmark_button.dart';
import 'rating_label.dart';

/// Kartu studio dengan foto. Versi ringkas menampilkan jam kosong, versi
/// [featured] menampilkan kapasitas, fasilitas, dan status.
class StudioCard extends StatelessWidget {
  const StudioCard({
    super.key,
    required this.studio,
    this.featured = false,
    this.detailed = false,
  });

  final Studio studio;
  final bool featured;

  /// Kartu lebar di Hasil Pencarian: lokasi, fasilitas, dan status.
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final wide = featured || detailed;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return Material(
      color: colors.background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: colors.border),
      ),
      child: InkWell(
        onTap: () => context.openStudio(studio),
        child: Padding(
          padding: const EdgeInsets.all(1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: featured ? 176 : 136,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppRadius.card - 1),
                        ),
                        child: Ink.image(
                          image: AssetImage(studio.photo),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      left: AppSpace.sm,
                      top: AppSpace.sm,
                      child: _Badge(
                        label: featured
                            ? 'Rating Tertinggi'
                            : studio.distanceLabel,
                        showStar: featured,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: BookmarkButton(studio, onPhoto: true),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.sm,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          spacing: AppSpace.sm,
                          children: [
                            Expanded(
                              child: Text(
                                studio.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.subtitle.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                            RatingLabel(studio, showCount: wide),
                          ],
                        ),
                        Row(
                          spacing: AppSpace.xs,
                          children: [
                            if (wide)
                              AppIcon(
                                'location',
                                color: colors.textSecondary,
                                size: 16,
                              ),
                            Expanded(
                              child: Text(
                                [
                                  studio.room,
                                  studio.area,
                                  if (featured) studio.distanceLabel,
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: caption,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (wide) _Facilities(studio),
                    if (!featured)
                      Wrap(
                        spacing: AppSpace.sm,
                        runSpacing: AppSpace.sm,
                        children: [
                          for (final slot in studio.slots) _SlotTag(slot),
                        ],
                      ),
                    if (wide)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.xs),
                        child: ColoredBox(
                          color: colors.border,
                          child: const SizedBox(
                            height: 1,
                            width: double.infinity,
                          ),
                        ),
                      ),
                    Row(
                      spacing: AppSpace.xs,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: AppSpace.xs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                studio.priceLabel,
                                style: AppText.label.copyWith(
                                  color: colors.accent,
                                ),
                              ),
                              Text('/ jam', style: caption),
                            ],
                          ),
                        ),
                        if (wide)
                          Text(
                            studio.slots.isEmpty
                                ? 'Penuh hari ini'
                                : 'Tersedia',
                            style: AppText.label.copyWith(
                              color: studio.slots.isEmpty
                                  ? colors.textSecondary
                                  : colors.success,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.showStar});

  final String label;
  final bool showStar;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.xs,
          children: [
            if (showStar) AppIcon('star', color: colors.textPrimary, size: 14),
            Text(
              label,
              style: AppText.caption.copyWith(color: colors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotTag extends StatelessWidget {
  const _SlotTag(this.time);

  final String time;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadius.tag),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text(
          time,
          style: AppText.caption.copyWith(color: colors.textPrimary),
        ),
      ),
    );
  }
}

class _Facilities extends StatelessWidget {
  const _Facilities(this.studio);

  final Studio studio;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.textSecondary;
    return Row(
      spacing: AppSpace.sm,
      children: [
        Expanded(
          child: Row(
            spacing: AppSpace.xs,
            children: [
              AppIcon('people', color: color, size: 16),
              Text(
                studio.capacityLabel,
                style: AppText.caption.copyWith(color: color),
              ),
            ],
          ),
        ),
        for (final (icon, label) in const [
          ('ac', 'AC'),
          ('wifi', 'Wi-Fi'),
          ('parking', 'Parkir'),
        ])
          if (studio.facilities.contains(label))
            Semantics(
              label: label,
              child: AppIcon(icon, color: color, size: 16),
            ),
      ],
    );
  }
}
