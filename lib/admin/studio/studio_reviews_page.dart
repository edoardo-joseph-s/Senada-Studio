import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_partners.dart';
import '../pages/reviews_page.dart';
import '../pages/studios_page.dart' show PhotoRow;
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';

enum _Tab { all, unanswered, photos }

/// Ulasan untuk studio yang sedang dibuka.
class StudioReviewsPage extends StatefulWidget {
  const StudioReviewsPage({super.key});

  @override
  State<StudioReviewsPage> createState() => _StudioReviewsPageState();
}

class _StudioReviewsPageState extends State<StudioReviewsPage> {
  var _tab = _Tab.all;

  Future<void> _reply(PanelReview review) async {
    final admin = context.admin;
    var text = '';
    final sent = await showPanelDialog(
      context,
      title: 'Balas ${review.author}',
      text: 'Balasanmu terlihat oleh semua orang di aplikasi.',
      confirm: 'Kirim Balasan',
      canConfirm: () => text.trim().isNotEmpty,
      children: (_, update) => [
        PanelField(
          'Balasan',
          hint: 'Tulis balasan',
          lines: 4,
          maxLength: 300,
          onChanged: (value) {
            text = value;
            update();
          },
        ),
      ],
    );
    if (!sent || !mounted) return;
    admin.change(() => review.reply = text.trim());
    context.toast('Balasan terkirim');
  }

  void _report(PanelReview review) {
    context.admin.change(
      () => review
        ..report = 'Dilaporkan pemilik'
        ..fromOwner = true,
    );
    context.toast('Ulasan dilaporkan ke tim Senada');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final info = admin.studio.info;
    final all = admin.studioReviews;
    final shown = [
      for (final r in all)
        if (switch (_tab) {
          _Tab.all => true,
          _Tab.unanswered => r.reply == null,
          _Tab.photos => r.photos.isNotEmpty,
        })
          r,
    ];
    final counts = admin.studio.starCounts;
    return PanelScaffold(
      title: 'Ulasan',
      area: PanelArea.studioProfile,
      children: [
        if (all.isEmpty)
          const EmptyPanel(
            icon: 'star_outline',
            title: 'Belum ada ulasan',
            text: 'Penyewa bisa menulis ulasan setelah sesinya selesai.',
          )
        else
          TwoColumns(
            main: [
              FilterTabs(
                {
                  _Tab.all: 'Semua',
                  _Tab.unanswered: 'Belum dibalas (${admin.unanswered.length})',
                  _Tab.photos: 'Dengan foto',
                },
                selected: _tab,
                onSelected: (tab) => setState(() => _tab = tab),
              ),
              if (shown.isEmpty)
                const EmptyPanel(
                  icon: 'star_outline',
                  title: 'Nggak ada ulasan di sini',
                  text: 'Semua ulasan di bagian ini sudah kamu tangani.',
                ),
              for (final review in shown)
                PanelCard(
                  spacing: AppSpace.md,
                  children: [
                    ReviewHeader(
                      review,
                      detail: '${review.room} · ${review.date.dateLabel}',
                      status: review.report != null && review.fromOwner
                          ? const StatusDot('Dilaporkan', StatusKind.waiting)
                          : null,
                    ),
                    PanelText(review.text),
                    if (review.photos.isNotEmpty)
                      PhotoRow(review.photos, size: const Size(96, 96)),
                    if (review.reply case final reply?)
                      SummaryBox([
                        SizedBox(
                          width: double.infinity,
                          child: TwoLines('Balasan kamu', reply),
                        ),
                      ])
                    else
                      Row(
                        spacing: AppSpace.sm,
                        children: [
                          PanelButton.outline(
                            'Balas',
                            onPressed: () => _reply(review),
                          ),
                          if (review.report == null)
                            PanelButton.outline(
                              'Laporkan',
                              onPressed: () => _report(review),
                            ),
                        ],
                      ),
                  ],
                ),
            ],
            side: [
              PanelCard(
                title: '${info.rating} dari 5'.replaceAll('.', ','),
                text: '${info.reviewCount} ulasan',
                spacing: AppSpace.md,
                children: [
                  for (final (index, count) in counts.indexed)
                    Semantics(
                      label: 'Bintang ${5 - index}, $count ulasan',
                      excludeSemantics: true,
                      child: Row(
                        spacing: AppSpace.md,
                        children: [
                          PanelText('${5 - index}', muted: true),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: info.reviewCount == 0
                                  ? 0
                                  : count / info.reviewCount,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(AppSpace.xs),
                              backgroundColor: context.colors.surface,
                              color: context.colors.accent,
                            ),
                          ),
                          SizedBox(
                            width: 32,
                            child: PanelText(
                              '$count',
                              muted: true,
                              align: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}
