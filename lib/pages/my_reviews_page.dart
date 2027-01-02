import 'package:material_ui/material_ui.dart';

import '../models/dates.dart';
import '../models/order.dart';
import '../models/review.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_page.dart';
import '../widgets/order_parts.dart';
import '../widgets/overlays.dart';
import '../widgets/review_card.dart';
import '../widgets/switch_row.dart';
import 'navigation.dart';

class MyReviewsPage extends StatelessWidget {
  const MyReviewsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final waiting = (app.orders ?? const <Order>[])
        .where((o) => o.status == OrderStatus.done && !o.reviewed)
        .toList();
    final loaded = app.myReviews;
    final reviews = loaded ?? const <Review>[];
    return AppPage(
      title: 'Ulasan Saya',
      padding: AppPage.listPadding,
      empty: loaded == null
          ? LoadState(app.errorOf('/ulasan'), onRetry: app.touch)
          : waiting.isEmpty && reviews.isEmpty
          ? const EmptyState(
              icon: 'star_outline',
              title: 'Belum ada ulasan',
              message:
                  'Ulasan bisa kamu tulis setelah sesi pertama kamu selesai.',
            )
          : null,
      children: [
        if (waiting.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [
              _title(context, 'Belum Diulas'),
              for (final order in waiting)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.md,
                    children: [
                      _studio(
                        order.studio.photo,
                        order.studio.name,
                        order.start,
                      ),
                      AppButton(
                        'Tulis Ulasan',
                        onPressed: () => context.writeReview(order),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (reviews.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.lg,
            children: [
              _title(context, 'Sudah Diulas (${reviews.length})'),
              for (final (index, item) in reviews.indexed) ...[
                if (index > 0) const Divider(),
                _review(context, item),
              ],
            ],
          ),
      ],
    );
  }

  Widget _title(BuildContext context, String text) => Text(
    text,
    style: AppText.subtitle.copyWith(color: context.colors.textPrimary),
  );

  Widget _studio(String? photo, String name, DateTime date) => Row(
    spacing: AppSpace.md,
    children: [
      PhotoThumb(photo, size: 48),
      Expanded(child: TitleText(name, date.shortLabel)),
    ],
  );

  Widget _review(BuildContext context, Review item) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.sm,
      children: [
        _studio(item.studioPhoto, item.studioName, item.session),
        if (item.hiddenReason == null) StarRow(item.stars, size: 14),
        if (item.text.isNotEmpty)
          Text(
            item.text,
            style: AppText.body.copyWith(color: colors.textPrimary),
          ),
        if (item.hiddenReason case final reason?) ...[
          StatusPill('Disembunyikan', color: colors.error),
          Text(
            reason,
            style: AppText.caption.copyWith(color: colors.textSecondary),
          ),
        ],
      ],
    );
  }
}
