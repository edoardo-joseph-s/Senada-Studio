import 'package:material_ui/material_ui.dart';

import '../models/search_filter.dart';
import '../models/studio.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_chip.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/overlays.dart';
import '../widgets/rating_label.dart';
import '../widgets/review_card.dart';
import 'navigation.dart';

/// Isi tab Favorit.
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  /// `null` berarti urut sesuai waktu disimpan.
  StudioSort? _sort;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final saved = app.saved;
    Widget? empty;
    if (!app.signedIn) {
      empty = EmptyState(
        icon: 'bookmark',
        title: 'Kamu belum masuk',
        message: 'Masuk buat simpan studio yang kamu suka.',
        action: 'Masuk',
        onAction: context.signIn,
      );
    } else if (saved == null) {
      empty = LoadState(app.savedError, onRetry: app.touch);
    } else if (saved.isEmpty) {
      empty = EmptyState(
        icon: 'bookmark',
        title: 'Belum ada favorit',
        message:
            'Pencet ikon bookmark di studio yang kamu suka biar gampang dicari '
            'lagi.',
        action: 'Cari Studio',
        onAction: context.goHome,
      );
    }
    return AppPage(
      title: 'Favorit',
      showBack: false,
      headerLine: true,
      spacing: AppSpace.lg,
      empty: empty,
      padding: const EdgeInsets.only(top: AppSpace.lg, bottom: AppSpace.xl),
      children: [
        if (empty == null) ...[
          HorizontalList(
            gap: AppSpace.sm,
            children: [
              for (final sort in [null, ...StudioSort.values])
                AppChip(
                  label: sort?.label ?? 'Semua',
                  selected: sort == _sort,
                  onTap: () => setState(() => _sort = sort),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                for (final studio in _sort?.apply(saved!) ?? saved!)
                  _FavoriteCard(studio),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard(this.studio);

  final Studio studio;

  void _remove(BuildContext context) {
    final app = context.app;
    context.toggleSaved(studio);
    context.toast(
      'Dihapus dari Favorit',
      action: 'Urungkan',
      onAction: () {
        if (!app.isSaved(studio)) app.toggleSaved(studio).ignore();
      },
    );
  }

  String get _details {
    if (studio.isClosed) {
      return 'Sedang tidak tersedia';
    }
    return [
      studio.slots.isEmpty
          ? 'Penuh hari ini'
          : 'Slot terdekat: ${studio.slots.first}',
      'Kapasitas ${studio.capacityLabel}',
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return AppCard(
      onTap: () => context.openStudio(studio),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.md,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.sm,
            children: [
              Opacity(
                opacity: studio.isClosed ? 0.5 : 1,
                child: PhotoThumb(studio.photo),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.xs,
                  children: [
                    Text(
                      studio.name,
                      style: AppText.label.copyWith(color: colors.textPrimary),
                    ),
                    Row(
                      spacing: AppSpace.xs,
                      children: [
                        AppIcon(
                          'location',
                          color: colors.textSecondary,
                          size: 16,
                        ),
                        Expanded(child: Text(studio.location, style: caption)),
                      ],
                    ),
                    Wrap(
                      spacing: AppSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        RatingLabel(studio),
                        Text(
                          [
                            '(${studio.reviewCount})',
                            ?studio.distanceLabel,
                          ].join(' · '),
                          style: caption,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              AppIconButton(
                'bookmark_filled',
                label: 'Hapus ${studio.name} dari Favorit',
                onPressed: () => _remove(context),
              ),
            ],
          ),
          Text(_details, style: caption),
          const Divider(),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              Wrap(
                spacing: AppSpace.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    studio.priceLabel,
                    style: AppText.subtitle.copyWith(color: colors.accent),
                  ),
                  Text('/ jam', style: caption),
                ],
              ),
              studio.isClosed
                  ? AppButton.outline(
                      'Lihat Studio',
                      onPressed: () => context.openStudio(studio),
                    )
                  : AppButton(
                      studio.slots.isEmpty ? 'Cek Besok' : 'Pilih Jadwal',
                      style: studio.slots.isEmpty
                          ? AppButtonStyle.outline
                          : AppButtonStyle.primary,
                      onPressed: () => context.bookStudio(studio),
                    ),
            ],
          ),
        ],
      ),
    );
  }
}
