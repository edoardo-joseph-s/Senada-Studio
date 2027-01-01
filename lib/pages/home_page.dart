import 'package:material_ui/material_ui.dart';

import '../data/sample_studios.dart';
import '../models/search_filter.dart';
import '../models/studio.dart';
import '../theme/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_button.dart';
import '../widgets/app_chip.dart';
import '../widgets/app_icon.dart';
import '../widgets/map_preview.dart';
import '../widgets/overlays.dart';
import '../widgets/promo_banner.dart';
import '../widgets/search_field.dart';
import '../widgets/section_header.dart';
import '../widgets/studio_card.dart';
import '../widgets/studio_row.dart';
import 'filter_sheet.dart';
import 'location_sheet.dart';
import 'map_page.dart';
import 'navigation.dart';
import 'notifications_page.dart';
import 'search_page.dart';
import 'search_results_page.dart';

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
              onTap: () => showLocationSheet(context),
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
                          context.app.city,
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
            onPressed: () => context.push(const NotificationsPage()),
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
            onPressed: () => context.bookStudio(SampleStudios.gema),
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
            onPressed: () => context.openOrders(),
          ),
        ),
      ],
    );
  }

  void _openResults(
    BuildContext context, [
    SearchFilter filter = const SearchFilter(),
  ]) =>
      context.push(SearchResultsPage(query: context.app.city, filter: filter));

  Future<void> _openFilter(BuildContext context) async {
    final city = context.app.city;
    final filter = await showFilterSheet(
      context,
      const SearchFilter(),
      count: (filter) => filter.apply(SampleStudios.all, city).length,
    );
    if (filter != null && context.mounted) _openResults(context, filter);
  }

  Widget _search(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.md,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
          child: SearchField(
            onTap: () => context.push(const SearchPage()),
            onFilter: () => _openFilter(context),
          ),
        ),
        HorizontalList(
          gap: AppSpace.sm,
          children: [
            // Di design, kategori lain membuka Hasil Pencarian.
            for (final category in studioCategories)
              AppChip(
                label: category,
                selected: category == allCategories,
                onTap: () =>
                    _openResults(context, SearchFilter(category: category)),
              ),
          ],
        ),
      ],
    );
  }

  Widget _availableToday(BuildContext context) {
    final studios = SampleStudios.all.where(
      (s) => s.city.contains(context.app.city) && s.slots.isNotEmpty,
    );
    if (studios.isEmpty) return const SizedBox.shrink();
    return _Section(
      header: SectionHeader(
        title: 'Tersedia Hari Ini',
        onAction: () => _openResults(context),
      ),
      child: HorizontalList(
        children: [
          for (final studio in studios)
            SizedBox(width: 232, child: StudioCard(studio: studio)),
        ],
      ),
    );
  }

  Widget _nearest(BuildContext context) {
    return _Section(
      header: SectionHeader(
        title: 'Studio Terdekat',
        onAction: () => _openResults(context),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: Column(
          children: [
            for (final (index, studio)
                in StudioSort.nearest
                    .apply(_inCity(context))
                    .take(2)
                    .indexed) ...[
              if (index > 0)
                Divider(height: 1, thickness: 1, color: context.colors.border),
              StudioRow(studio),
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
        onAction: () =>
            _openResults(context, const SearchFilter(sort: StudioSort.rating)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: StudioCard(studio: _topStudio(context), featured: true),
      ),
    );
  }

  Widget _map(BuildContext context) {
    return _Section(
      header: SectionHeader(
        title: 'Jelajahi di Peta',
        action: 'Buka Peta',
        showArrow: true,
        onAction: () => context.push(const MapPage()),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: MapPreview(onTap: () => context.push(const MapPage())),
      ),
    );
  }

  Iterable<Studio> _inCity(BuildContext context) =>
      const SearchFilter().apply(SampleStudios.all, context.app.city);

  /// Kalau rating sama, yang ulasannya paling banyak.
  Studio _topStudio(BuildContext context) => _inCity(context).reduce(
    (a, b) =>
        b.rating > a.rating ||
            b.rating == a.rating && b.reviewCount > a.reviewCount
        ? b
        : a,
  );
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
