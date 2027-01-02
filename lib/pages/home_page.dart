import 'package:material_ui/material_ui.dart';

import '../models/search_filter.dart';
import '../models/studio.dart';
import '../theme/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_button.dart';
import '../widgets/app_chip.dart';
import '../widgets/app_icon.dart';
import '../widgets/overlays.dart';
import '../widgets/promo_banner.dart';
import '../widgets/search_field.dart';
import '../widgets/section_header.dart';
import '../widgets/studio_card.dart';
import '../widgets/studio_map.dart';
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
            ..._studios(context),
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
    final banners = context.app.banners;
    if (banners.isEmpty) return const SizedBox.shrink();
    return HorizontalList(
      children: [
        for (final banner in banners)
          SizedBox(
            width: width,
            child: PromoBanner(
              title: banner.title,
              subtitle: banner.text,
              button: banner.button,
              photo: banner.photo,
              onPressed: () => _openBanner(context, banner.target),
            ),
          ),
      ],
    );
  }

  /// [target] dari panel: `pesanan`, `studio/<id>`, atau `pencarian`.
  void _openBanner(BuildContext context, String target) {
    if (target == 'pesanan') return context.openOrders();
    final studio = context.app.studios
        ?.where((s) => target == 'studio/${s.id}')
        .firstOrNull;
    studio == null ? _openResults(context) : context.openStudio(studio);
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
      count: (filter) =>
          filter.apply(context.app.studios ?? const [], city).length,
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
            for (final category in [
              allCategories,
              ...context.app.choices('kategori'),
            ])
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

  List<Widget> _studios(BuildContext context) {
    final app = context.app;
    final all = app.studios;
    if (all == null) {
      return [_padded(LoadState(app.studiosError, onRetry: app.touch))];
    }
    final studios = const SearchFilter().apply(all, app.city);
    if (studios.isEmpty) {
      return [
        _padded(
          EmptyState(
            icon: 'location',
            title: 'Belum ada studio di ${app.city}',
            message: 'Coba pilih kota lain, atau cek lagi nanti.',
            action: 'Pilih Lokasi',
            onAction: () => showLocationSheet(context),
          ),
        ),
      ];
    }
    return [
      _availableToday(context, studios),
      _nearest(context, studios),
      _topRated(context, studios),
      _map(context, studios),
    ];
  }

  Widget _padded(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpace.screen,
      vertical: AppSpace.xl,
    ),
    child: child,
  );

  Widget _availableToday(BuildContext context, List<Studio> all) {
    final studios = all.where((s) => s.slots.isNotEmpty);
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

  Widget _nearest(BuildContext context, List<Studio> studios) {
    return _Section(
      header: SectionHeader(
        title: 'Studio Terdekat',
        onAction: () => _openResults(context),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: Column(
          children: [
            for (final (index, studio) in studios.take(2).indexed) ...[
              if (index > 0)
                Divider(height: 1, thickness: 1, color: context.colors.border),
              StudioRow(studio),
            ],
          ],
        ),
      ),
    );
  }

  Widget _topRated(BuildContext context, List<Studio> studios) {
    return _Section(
      header: SectionHeader(
        title: 'Populer & Rating Tertinggi',
        onAction: () =>
            _openResults(context, const SearchFilter(sort: StudioSort.rating)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: StudioCard(studio: _topStudio(studios), featured: true),
      ),
    );
  }

  Widget _map(BuildContext context, List<Studio> studios) {
    return _Section(
      header: SectionHeader(
        title: 'Jelajahi di Peta',
        action: 'Buka Peta',
        showArrow: true,
        onAction: () => context.push(const MapPage()),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
        child: MapPreview(
          studios,
          label: 'Buka peta studio di sekitar',
          onTap: () => context.push(const MapPage()),
        ),
      ),
    );
  }

  /// Kalau rating sama, yang ulasannya paling banyak.
  Studio _topStudio(List<Studio> studios) => studios.reduce((a, b) {
    final (ratingA, ratingB) = (a.rating ?? 0, b.rating ?? 0);
    return ratingB > ratingA ||
            ratingB == ratingA && b.reviewCount > a.reviewCount
        ? b
        : a;
  });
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
