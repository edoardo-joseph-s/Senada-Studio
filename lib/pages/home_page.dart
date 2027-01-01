import 'package:material_ui/material_ui.dart';

import '../data/sample_studios.dart';
import '../models/studio.dart';
import '../theme/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_button.dart';
import '../widgets/app_chip.dart';
import '../widgets/app_icon.dart';
import '../widgets/map_preview.dart';
import '../widgets/overlays.dart';
import '../widgets/promo_banner.dart';
import '../widgets/section_header.dart';
import '../widgets/studio_card.dart';
import '../widgets/studio_row.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: AppSpace.sm, bottom: AppSpace.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.xl,
          children: [
            _header(context),
            _banners(context),
            _search(context),
            _availableToday(context),
            _nearest(context),
            _topRated(context),
            _map(context),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: InkWell(
              onTap: () => context.comingSoon('Pilih Lokasi'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lokasi saat ini',
                    style: AppText.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpace.xs,
                    children: [
                      Flexible(
                        child: Text(
                          'Jakarta Barat',
                          overflow: TextOverflow.ellipsis,
                          style: AppText.subtitle.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      AppIcon('chevron_down', color: colors.textPrimary),
                    ],
                  ),
                ],
              ),
            ),
          ),
          AppIconButton(
            'bell',
            label: 'Notifikasi',
            circled: true,
            onPressed: () => context.comingSoon('Notifikasi'),
          ),
        ],
      ),
    );
  }

  Widget _banners(BuildContext context) {
    // Banner berikutnya mengintip 20px di kanan, seperti di design.
    final width =
        MediaQuery.sizeOf(context).width - 2 * AppSpace.screen - AppSpace.md;
    return HorizontalList(
      children: [
        SizedBox(
          width: width,
          child: PromoBanner(
            title: 'Masih ada slot malam ini',
            subtitle: 'Gema Studio kosong jam 19:00 dan 20:00',
            button: 'Lihat Slot',
            photo: 'assets/images/home/banner_slot.jpg',
            onPressed: () => context.comingSoon('Pilih Jadwal'),
          ),
        ),
        SizedBox(
          width: width,
          child: PromoBanner(
            title: 'Jadwal kamu berubah?',
            subtitle: 'Ganti jam langsung dari Detail Pesanan sampai H-1',
            button: 'Lihat Pesanan',
            photo: 'assets/images/home/banner_jadwal.jpg',
            dimPhoto: true,
            onPressed: () => context.comingSoon('Pesanan'),
          ),
        ),
      ],
    );
  }

  Widget _search(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: Material(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.field),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.comingSoon('Cari'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpace.lg, 2, 7, 2),
                child: Row(
                  spacing: AppSpace.sm,
                  children: [
                    AppIcon('search', color: colors.textPrimary),
                    Expanded(
                      child: Text(
                        'Cari studio atau area',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(color: colors.textMuted),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Filter',
                      child: InkResponse(
                        radius: 22,
                        onTap: () => context.comingSoon('Filter'),
                        child: AppIcon(
                          'filter',
                          color: colors.textPrimary,
                          size: 44,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        HorizontalList(
          gap: AppSpace.sm,
          children: [
            AppChip(label: 'Semua', selected: true, onTap: () {}),
            // Di design, kategori lain membuka Hasil Pencarian.
            for (final label in const [
              'Rehearsal',
              'Recording',
              'Podcast',
              'Mixing',
            ])
              AppChip(
                label: label,
                onTap: () => context.comingSoon('Hasil Pencarian'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _availableToday(BuildContext context) {
    return _Section(
      header: SectionHeader(
        title: 'Tersedia Hari Ini',
        onAction: () => context.comingSoon('Hasil Pencarian'),
      ),
      child: HorizontalList(
        children: [
          for (final studio in SampleStudios.availableToday)
            SizedBox(width: 232, child: _card(context, studio)),
        ],
      ),
    );
  }

  Widget _nearest(BuildContext context) {
    return _Section(
      header: SectionHeader(
        title: 'Studio Terdekat',
        onAction: () => context.comingSoon('Hasil Pencarian'),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: Column(
          children: [
            for (final (index, studio) in SampleStudios.nearest.indexed) ...[
              if (index > 0)
                Divider(height: 1, thickness: 1, color: context.colors.border),
              StudioRow(
                studio: studio,
                saved: context.app.saved.contains(studio),
                onTap: () => context.comingSoon('Detail Studio'),
                onToggleSaved: () => context.app.toggleSaved(studio),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _topRated(BuildContext context) {
    return _Section(
      header: SectionHeader(
        title: 'Populer & Rating Tertinggi',
        onAction: () => context.comingSoon('Hasil Pencarian'),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: _card(context, SampleStudios.topRated, featured: true),
      ),
    );
  }

  Widget _map(BuildContext context) {
    return _Section(
      header: SectionHeader(
        title: 'Jelajahi di Peta',
        action: 'Buka Peta',
        showArrow: true,
        onAction: () => context.comingSoon('Peta'),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: MapPreview(onTap: () => context.comingSoon('Peta')),
      ),
    );
  }

  Widget _card(BuildContext context, Studio studio, {bool featured = false}) {
    return StudioCard(
      studio: studio,
      featured: featured,
      saved: context.app.saved.contains(studio),
      onTap: () => context.comingSoon('Detail Studio'),
      onToggleSaved: () => context.app.toggleSaved(studio),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.header, required this.child});

  final Widget header;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [header, child],
    );
  }
}
