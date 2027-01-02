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
    await _decide(review, reason);
  }

  /// Menyembunyikan karena [hideReason], atau menampilkannya kalau kosong.
  Future<void> _decide(PanelReview review, [String? hideReason]) async {
    final admin = context.admin;
    final saved = await context.attempt(
      () => admin.act(
        'POST',
        '/ulasan/${review.code}/tampil',
        const {'ulasan', 'studios'},
        {'tampil': hideReason == null, 'alasan': ?hideReason},
      ),
    );
    if (saved && mounted) context.toast('Keputusan ulasan disimpan');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final reported = admin.reviews(reported: true);
    final shown = [
      for (final r in _tab == _Tab.reported ? reported : admin.reviews())
        if ((_tab != _Tab.hidden || r.hidden) &&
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
                _Tab.reported: 'Dilaporkan (${reported.length})',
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
                    : !review.reported
                    ? const StatusDot('Tampil', StatusKind.success)
                    : StatusDot(
                        review.reportLabel,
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
                      onPressed: edit(() => _decide(review)),
                    )
                  else ...[
                    if (review.reported)
                      PanelButton.outline(
                        'Tetap Tampilkan',
                        onPressed: edit(() => _decide(review)),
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
