import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_partners.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import 'bookings_page.dart';

enum _Tab { reported, all, hidden }

/// Ulasan dari semua studio, diperiksa tim Senada.
class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key});

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  var _tab = _Tab.reported;
  String _studio = allStudios;

  Future<void> _hide(PanelReview review) async {
    const reasons = [
      'Promosi atau spam',
      'Berisi data pribadi',
      'Kata kasar',
      'Salah studio',
    ];
    var reason = reasons.first;
    final confirmed = await showPanelDialog(
      context,
      title: 'Sembunyikan ulasan ini?',
      text: 'Ulasan hilang dari aplikasi dan nggak dihitung di rating studio.',
      confirm: 'Sembunyikan',
      children: (_, update) => [
        RadioRows(
          {for (final option in reasons) option: (option, null)},
          selected: reason,
          onChanged: (value) {
            reason = value;
            update();
          },
        ),
      ],
    );
    if (!confirmed || !mounted) return;
    _decide(review, 'Menyembunyikan', hidden: true);
  }

  void _decide(PanelReview review, String verb, {required bool hidden}) {
    context.admin.act('$verb ulasan ${review.author}', 'Ulasan', () {
      review
        ..hidden = hidden
        ..report = null;
    });
    context.toast('Keputusan ulasan disimpan');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final reviews = admin.reviews;
    final shown = [
      for (final r in reviews)
        if (switch (_tab) {
              _Tab.reported => r.report != null,
              _Tab.all => true,
              _Tab.hidden => r.hidden,
            } &&
            (_studio == allStudios || r.studio == _studio))
          r,
    ];
    VoidCallback? edit(VoidCallback action) =>
        context.ifCanEdit(PanelArea.studios, action);
    return PanelScaffold(
      title: 'Ulasan',
      area: PanelArea.studios,
      children: [
        ToolRow(
          start: [
            FilterTabs(
              {
                _Tab.reported: 'Dilaporkan (${admin.reportedReviews})',
                _Tab.all: 'Semua',
                _Tab.hidden: 'Disembunyikan',
              },
              selected: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
          ],
          end: [
            PanelDropdown(
              [allStudios, for (final s in admin.studios) s.name],
              selected: _studio,
              onSelected: (value) => setState(() => _studio = value),
            ),
          ],
        ),
        if (shown.isEmpty)
          const EmptyPanel(
            icon: 'star_outline',
            title: 'Nggak ada ulasan di sini',
            text: 'Ulasan yang dilaporkan muncul di sini buat diperiksa.',
          ),
        for (final review in shown)
          PanelCard(
            spacing: AppSpace.md,
            children: [
              ReviewHeader(
                review,
                detail:
                    '${review.studio}, ${review.room} · '
                    '${review.date.dateLabel}',
                status: review.hidden
                    ? const StatusDot('Disembunyikan', StatusKind.neutral)
                    : review.report == null
                    ? const StatusDot('Tampil', StatusKind.success)
                    : StatusDot(
                        review.report!,
                        review.fromOwner
                            ? StatusKind.waiting
                            : StatusKind.failed,
                      ),
              ),
              PanelText(review.text),
              ToolRow(
                end: [
                  if (review.hidden)
                    PanelButton.outline(
                      'Tampilkan Lagi',
                      onPressed: edit(
                        () => _decide(review, 'Menampilkan', hidden: false),
                      ),
                    )
                  else ...[
                    if (review.report != null)
                      PanelButton.outline(
                        'Tetap Tampilkan',
                        onPressed: edit(
                          () =>
                              _decide(review, 'Mempertahankan', hidden: false),
                        ),
                      ),
                    PanelButton(
                      'Sembunyikan',
                      onPressed: edit(() => _hide(review)),
                    ),
                  ],
                ],
              ),
            ],
          ),
        const PanelNote(
          'Ulasan jujur yang negatif tetap tampil. Sembunyikan cuma kalau '
          'berisi promosi, data pribadi, kata kasar, atau salah studio.',
        ),
      ],
    );
  }
}

class ReviewHeader extends StatelessWidget {
  const ReviewHeader(
    this.review, {
    super.key,
    required this.detail,
    this.status,
  });

  final PanelReview review;
  final String detail;
  final Widget? status;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.md,
    children: [
      InitialsAvatar(initialsOf(review.author)),
      Expanded(child: TwoLines(review.author, detail)),
      Semantics(
        label: 'Bintang ${review.stars}',
        excludeSemantics: true,
        child: Row(
          spacing: AppSpace.xs,
          children: [
            AppIcon('star', color: context.colors.accentText, size: 16),
            PanelText('${review.stars}', strong: true),
          ],
        ),
      ),
      ?status,
    ],
  );
}
