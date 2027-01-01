import 'package:material_ui/material_ui.dart';

import '../data/sample_details.dart';
import '../models/review.dart';
import '../models/studio.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_chip.dart';
import '../widgets/app_page.dart';
import '../widgets/choice_list.dart';
import '../widgets/overlays.dart';
import '../widgets/review_card.dart';

class ReviewsPage extends StatefulWidget {
  const ReviewsPage(this.studio, {super.key});

  final Studio studio;

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  bool _withPhoto = false;
  int? _stars;

  void _filter({bool withPhoto = false, int? stars}) => setState(() {
    _withPhoto = withPhoto;
    _stars = stars;
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reviews = [
      for (final review in SampleDetails.reviews)
        if ((!_withPhoto || review.photos.isNotEmpty) &&
            (_stars == null || review.stars == _stars))
          review,
    ];
    return AppPage(
      title: 'Ulasan',
      subtitle: widget.studio.title,
      headerLine: true,
      padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
      spacing: AppSpace.lg,
      empty: reviews.isEmpty
          ? const EmptyState(
              icon: 'star_outline',
              title: 'Belum ada ulasan',
              message: 'Coba pilih filter lain.',
            )
          : null,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: _Summary(widget.studio),
        ),
        HorizontalList(
          gap: AppSpace.sm,
          children: [
            AppChip(
              label: 'Semua',
              selected: !_withPhoto && _stars == null,
              onTap: _filter,
            ),
            AppChip(
              label: 'Dengan Foto',
              selected: _withPhoto,
              onTap: () => _filter(withPhoto: true),
            ),
            for (var star = 5; star > 0; star--)
              AppChip(
                label: '$star',
                icon: 'star',
                selected: _stars == star,
                onTap: () => _filter(stars: star),
              ),
          ],
        ),
        for (final (index, review) in reviews.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (index == 0)
                  const SizedBox(height: AppSpace.sm)
                else ...[
                  const Divider(),
                  const SizedBox(height: AppSpace.lg),
                ],
                ReviewCard(review, room: widget.studio.room),
                // Balasan studio sudah punya jaraknya sendiri.
                if (review.reply == null) const SizedBox(height: AppSpace.lg),
                Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    onTap: () => showReportSheet(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      child: Text(
                        'Laporkan',
                        style: AppText.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.studio);

  final Studio studio;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    final spread = ratingSpread(studio.rating, studio.reviewCount);
    return AppCard(
      child: IntrinsicHeight(
        child: Row(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpace.xs,
              children: [
                Text(
                  '${studio.rating}',
                  style: AppText.display.copyWith(color: colors.textPrimary),
                ),
                StarRow(studio.rating.round(), size: 14),
                Text('${studio.reviewCount} ulasan', style: caption),
              ],
            ),
            VerticalDivider(width: 33, thickness: 1, color: colors.border),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpace.xs,
                children: [
                  for (final (index, count) in spread.indexed)
                    Row(
                      spacing: AppSpace.sm,
                      children: [
                        Text(
                          '${5 - index}',
                          style: caption.copyWith(color: colors.textPrimary),
                        ),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: count / studio.reviewCount,
                            minHeight: 8,
                            color: colors.textPrimary,
                            backgroundColor: colors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.full),
                          ),
                        ),
                        SizedBox(
                          width: MediaQuery.textScalerOf(context).scale(26),
                          child: Text(
                            '$count',
                            textAlign: TextAlign.end,
                            style: caption,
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
    );
  }
}

Future<void> showReportSheet(BuildContext context) async {
  final sent = await showAppSheet<bool>(
    context,
    title: 'Laporkan ulasan',
    child: const _ReportForm(),
  );
  if (sent == true && context.mounted) {
    context.toast('Laporan terkirim, makasih');
  }
}

class _ReportForm extends StatefulWidget {
  const _ReportForm();

  @override
  State<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<_ReportForm> {
  static const _reasons = [
    'Promosi atau spam',
    'Kata kasar',
    'Bukan soal studio ini',
    'Alasan lain',
  ];
  String _reason = _reasons.first;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        Text(
          'Tim Senada mengecek laporanmu. Penulisnya nggak tahu siapa yang '
          'melapor.',
          style: AppText.caption.copyWith(color: context.colors.textSecondary),
        ),
        ChoiceList(
          options: _reasons,
          selected: _reason,
          onChanged: (reason) => setState(() => _reason = reason),
        ),
        // shortcut: laporannya belum dikirim ke mana-mana, sambungkan ke API.
        AppButton(
          'Kirim Laporan',
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
  }
}
