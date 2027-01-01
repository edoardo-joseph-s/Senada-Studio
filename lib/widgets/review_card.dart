import 'package:material_ui/material_ui.dart';

import '../models/review.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

class StarRow extends StatelessWidget {
  const StarRow(this.stars, {super.key, this.size = 16});

  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$stars dari 5 bintang',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: size == 16 ? AppSpace.xxs : AppSpace.xs,
        children: [
          for (var i = 1; i <= 5; i++)
            AppIcon(
              i <= stars ? 'star' : 'star_outline',
              color: context.colors.textPrimary,
              size: size,
            ),
        ],
      ),
    );
  }
}

/// Lingkaran abu-abu dengan gambar orang.
class AvatarCircle extends StatelessWidget {
  const AvatarCircle({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: size > 40 ? colors.border : colors.surface,
        shape: BoxShape.circle,
      ),
      child: AppIcon('avatar', color: colors.textSecondary, size: size),
    );
  }
}

class ReviewCard extends StatelessWidget {
  const ReviewCard(this.review, {super.key, required this.room});

  final Review review;

  /// Jenis ruangan, mis. `Deluxe Room`.
  final String room;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.sm,
      children: [
        Row(
          spacing: AppSpace.md,
          children: [
            const AvatarCircle(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    review.author,
                    style: AppText.subtitle.copyWith(color: colors.textPrimary),
                  ),
                  Text(review.when, style: caption),
                ],
              ),
            ),
            StarRow(review.stars),
          ],
        ),
        Text('$room · ${review.room}', style: caption),
        Text(
          review.text,
          style: AppText.body.copyWith(color: colors.textPrimary),
        ),
        if (review.photos.isNotEmpty)
          Wrap(
            spacing: AppSpace.sm,
            children: [
              for (final photo in review.photos) PhotoThumb(photo, size: 56),
            ],
          ),
        if (review.reply != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: AppSpace.sm),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.field),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.xs,
              children: [
                Text(
                  'Balasan studio',
                  style: AppText.label.copyWith(color: colors.textPrimary),
                ),
                Text(review.reply!, style: caption),
              ],
            ),
          ),
      ],
    );
  }
}

/// Foto kotak dengan sudut membulat.
class PhotoThumb extends StatelessWidget {
  const PhotoThumb(this.photo, {super.key, this.size = 64});

  final String photo;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.tag),
      child: Image.asset(
        photo,
        width: size,
        height: size,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );
  }
}
