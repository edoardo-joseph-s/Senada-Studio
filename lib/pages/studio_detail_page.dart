import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/studio.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_chip.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/overlays.dart';
import '../widgets/photo.dart';
import '../widgets/review_card.dart';
import '../widgets/section_header.dart';
import '../widgets/studio_map.dart';
import 'equipment_page.dart';
import 'map_page.dart';
import 'navigation.dart';
import 'photo_viewer.dart';
import 'reviews_page.dart';

class StudioDetailPage extends StatefulWidget {
  const StudioDetailPage(this.studio, {super.key});

  final Studio studio;

  @override
  State<StudioDetailPage> createState() => _StudioDetailPageState();
}

class _StudioDetailPageState extends State<StudioDetailPage> {
  late Studio studio;
  int _photo = 0;

  /// shortcut: tautannya belum bisa dibuka, ganti dengan domain web atau app
  /// link begitu sudah ada.
  void _share() {
    Clipboard.setData(
      ClipboardData(
        text: Uri(scheme: 'senada', path: studio.name).toString(),
      ),
    );
    context.toast('Tautan studio disalin');
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final loaded = app.studio(widget.studio);
    if (loaded == null) {
      return AppPage(
        title: 'Detail Studio',
        empty: LoadState(app.studioError(widget.studio), onRetry: app.touch),
        children: const [],
      );
    }
    studio = loaded;
    if (studio.isClosed) return _ClosedStudio(studio);
    final reviews = app.reviews(studio);
    final gear = [for (final room in studio.rooms) ...room.gear];
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return Scaffold(
      bottomNavigationBar: BottomBar(
        child: Row(
          spacing: AppSpace.lg,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(studio.room, style: caption),
                  Wrap(
                    spacing: AppSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        studio.priceLabel,
                        style: AppText.title.copyWith(color: colors.accent),
                      ),
                      Text(
                        '/ jam',
                        style: caption.copyWith(color: colors.textPrimary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            AppButton(
              'Pilih Jadwal',
              padding: AppSpace.xl,
              onPressed: () => context.bookStudio(studio),
            ),
          ],
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpace.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.xl,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.lg,
                children: [_gallery(context), _info(context)],
              ),
              _stats(context),
              _section(
                'Tentang Studio',
                Text(
                  studio.about,
                  style: AppText.body.copyWith(color: colors.textPrimary),
                ),
              ),
              _divider,
              _section(
                'Alat di ruangan',
                _iconGrid([
                  for (final item in gear.take(4)) (gearIcon(item), item.name),
                ], 2),
                spacing: AppSpace.lg,
                onAction: () => context.push(EquipmentPage(studio)),
              ),
              _divider,
              _section(
                'Fasilitas',
                _iconGrid([
                  for (final name in studio.facilities)
                    (
                      switch (name) {
                        'AC' => 'ac',
                        'Wi-Fi' => 'wifi',
                        'Parkir' => 'parking',
                        'Operator' => 'people',
                        _ => 'check',
                      },
                      name,
                    ),
                ], 3),
                spacing: AppSpace.lg,
              ),
              _divider,
              _section(
                'Aturan Studio',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.sm,
                  children: [for (final rule in studio.rules) BulletText(rule)],
                ),
              ),
              _divider,
              _section(
                'Ulasan',
                reviews == null || reviews.isEmpty
                    ? Text(
                        reviews == null
                            ? 'Memuat ulasan…'
                            : 'Belum ada ulasan.',
                        style: caption,
                      )
                    : ReviewCard(reviews.first, now: app.now()),
                spacing: AppSpace.lg,
                onAction: reviews == null || reviews.isEmpty
                    ? null
                    : _openReviews,
              ),
              _divider,
              _section(
                'Lokasi',
                MapPreview(
                  [studio],
                  label: 'Peta lokasi ${studio.name}',
                  onTap: () => context.push(MapPage(initial: studio)),
                ),
                action: 'Buka Peta',
                showArrow: true,
                onAction: () => context.push(MapPage(initial: studio)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openReviews() => context.push(ReviewsPage(studio));

  static const _divider = Padding(
    padding: EdgeInsets.symmetric(horizontal: AppSpace.screen),
    child: Divider(),
  );

  Widget _section(
    String title,
    Widget child, {
    VoidCallback? onAction,
    String action = 'Lihat semua',
    bool showArrow = false,
    double spacing = AppSpace.md,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: [
        SectionHeader(
          title: title,
          action: action,
          showArrow: showArrow,
          onAction: onAction,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: child,
        ),
      ],
    );
  }

  Widget _gallery(BuildContext context) {
    final photos = studio.photos;
    final saved = context.app.isSaved(studio);
    return Column(
      spacing: AppSpace.md,
      children: [
        SizedBox(
          height: 272,
          child: Stack(
            children: [
              PageView(
                onPageChanged: (index) => setState(() => _photo = index),
                children: [
                  for (final (index, photo) in photos.indexed)
                    Semantics(
                      button: true,
                      label: 'Foto ${index + 1} dari ${photos.length}',
                      child: GestureDetector(
                        onTap: () =>
                            showPhotoViewer(context, photos, initial: index),
                        child: Photo(photo),
                      ),
                    ),
                ],
              ),
              Positioned(
                left: AppSpace.screen,
                right: AppSpace.screen,
                top: AppSpace.lg,
                child: Row(
                  spacing: AppSpace.sm,
                  children: [
                    AppIconButton(
                      'arrow_left',
                      label: 'Kembali',
                      circled: true,
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    const Spacer(),
                    AppIconButton(
                      'share',
                      label: 'Bagikan',
                      circled: true,
                      onPressed: _share,
                    ),
                    AppIconButton(
                      saved ? 'bookmark_filled' : 'bookmark',
                      label: 'Simpan ${studio.name} ke Favorit',
                      circled: true,
                      onPressed: () => context.toggleSaved(studio),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: AppSpace.screen,
                bottom: AppSpace.lg,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.md,
                    vertical: AppSpace.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.alwaysDark,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    '${photos.isEmpty ? 0 : _photo + 1} / ${photos.length}',
                    style: AppText.caption.copyWith(
                      color: AppColors.alwaysLight,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        PhotoDots(
          count: photos.length,
          active: _photo,
          activeColor: context.colors.accent,
          color: context.colors.borderStrong,
        ),
      ],
    );
  }

  Widget _info(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          Row(
            children: [
              IgnorePointer(
                child: AppChip(
                  label: studio.categories.firstOrNull ?? 'Studio',
                  onTap: () {},
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    onTap: _openReviews,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpace.xs,
                        children: [
                          AppIcon('star', color: colors.textPrimary, size: 14),
                          Text(
                            studio.ratingLabel,
                            style: AppText.label.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              '(${studio.reviewCount} ulasan)',
                              style: caption,
                            ),
                          ),
                          AppIcon(
                            'chevron_right',
                            color: colors.textSecondary,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Semantics(
            header: true,
            child: Text(
              studio.name,
              style: AppText.display.copyWith(color: colors.textPrimary),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.xs,
            children: [
              if (studio.manager != null)
                Text('Dikelola oleh ${studio.manager}', style: caption),
              Row(
                spacing: AppSpace.xs,
                children: [
                  AppIcon('location', color: colors.textPrimary, size: 16),
                  Expanded(
                    child: Text(
                      [studio.location, ?studio.distanceLabel].join(' · '),
                      style: caption.copyWith(color: colors.textPrimary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stats(BuildContext context) {
    final colors = context.colors;
    Widget stat(String label, String value) => Column(
      spacing: AppSpace.xs,
      children: [
        Text(
          label,
          style: AppText.caption.copyWith(color: colors.textSecondary),
        ),
        Text(value, style: AppText.label.copyWith(color: colors.textPrimary)),
      ],
    );
    final cheapest = studio.rooms
        .where((room) => room.pricePerHour == studio.pricePerHour)
        .firstOrNull;
    final open =
        studio.openHours[switch (context.app.now().weekday) {
          DateTime.friday => 'jumat',
          DateTime.saturday || DateTime.sunday => 'akhirPekan',
          _ => 'seninKamis',
        }];
    final items = [
      stat('Kapasitas', studio.capacityLabel),
      stat('Ukuran', cheapest?.size ?? '-'),
      stat(
        'Jam Buka',
        open == null ? '-' : '${hourLabel(open.$1)}–${hourLabel(open.$2)}',
      ),
      stat('Room kosong', '${studio.freeRooms} dari ${studio.rooms.length}'),
    ];
    // Di layar sempit atau teks besar, barisnya bisa digeser.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: constraints.maxWidth - 2 * AppSpace.screen,
          ),
          child: IntrinsicHeight(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final (index, item) in items.indexed) ...[
                  if (index > 0)
                    VerticalDivider(
                      width: 2 * AppSpace.sm + 1,
                      thickness: 1,
                      color: colors.border,
                    ),
                  item,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconGrid(List<(String, String)> items, int columns) {
    final colors = context.colors;
    return Column(
      spacing: AppSpace.lg,
      children: [
        for (var start = 0; start < items.length; start += columns)
          Row(
            spacing: AppSpace.lg,
            children: [
              for (var i = start; i < start + columns; i++)
                Expanded(
                  child: i >= items.length
                      ? const SizedBox.shrink()
                      : Row(
                          spacing: AppSpace.md,
                          children: [
                            AppIcon(items[i].$1, color: colors.textPrimary),
                            Expanded(
                              child: Text(
                                items[i].$2,
                                style: AppText.body.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
            ],
          ),
      ],
    );
  }
}

class BulletText extends StatelessWidget {
  const BulletText(this.text, {super.key, this.marker = '•'});

  final String text;
  final String marker;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body.copyWith(color: context.colors.textPrimary);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
          child: Text(marker, textAlign: TextAlign.center, style: style),
        ),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}

class _ClosedStudio extends StatelessWidget {
  const _ClosedStudio(this.studio);

  final Studio studio;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return AppPage(
      title: 'Detail Studio',
      bottom: AppButton('Cari Studio Lain', onPressed: context.goHome),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Photo(studio.photo, height: 200),
        ),
        InfoBox(
          iconColor: colors.accentText,
          title: 'Sedang tidak tersedia',
          text:
              '${studio.closedReason ?? 'Studionya lagi tutup'}. '
              'Belum bisa dipesan dulu.',
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.xs,
          children: [
            Text(
              studio.name,
              style: AppText.title.copyWith(color: colors.textPrimary),
            ),
            Text(
              [studio.location, ?studio.distanceLabel].join(' · '),
              style: caption,
            ),
            Text(
              '${studio.ratingLabel} (${studio.reviewCount} ulasan) · '
              '${studio.priceLabel}/jam',
              style: caption,
            ),
          ],
        ),
        Text(
          'Booking yang sudah dibayar tetap diurus tim Senada.',
          style: AppText.body.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}
