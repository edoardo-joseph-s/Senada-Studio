import 'package:material_ui/material_ui.dart';

import '../data/sample_studios.dart';
import '../models/search_filter.dart';
import '../models/studio.dart';
import '../theme/app_theme.dart';
import '../widgets/app_chip.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/overlays.dart';
import '../widgets/search_field.dart';
import '../widgets/studio_card.dart';
import 'filter_sheet.dart';
import 'search_page.dart';

class SearchResultsPage extends StatefulWidget {
  const SearchResultsPage({
    super.key,
    required this.query,
    this.filter = const SearchFilter(),
    this.fetch = SampleStudios.fetch,
  });

  final String query;
  final SearchFilter filter;
  final Future<List<Studio>> Function() fetch;

  @override
  State<SearchResultsPage> createState() => _SearchResultsPageState();
}

class _SearchResultsPageState extends State<SearchResultsPage> {
  late SearchFilter _filter = widget.filter;
  late Future<List<Studio>> _studios = widget.fetch();

  Future<void> _openFilter(List<Studio> studios) async {
    final filter = await showFilterSheet(
      context,
      _filter,
      count: (filter) => filter.apply(studios, widget.query).length,
    );
    if (filter != null && mounted) setState(() => _filter = filter);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _studios,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const AppPage(
            title: 'Hasil Pencarian',
            children: [_Skeleton()],
          );
        }
        if (snapshot.hasError) {
          return AppPage(
            title: 'Hasil Pencarian',
            empty: EmptyState(
              icon: 'warning',
              title: 'Daftar belum bisa dimuat',
              message: 'Cek koneksi internetmu, lalu coba lagi.',
              action: 'Coba Lagi',
              onAction: () => setState(() {
                _studios = widget.fetch();
              }),
            ),
            children: const [],
          );
        }
        return _results(context, snapshot.data!);
      },
    );
  }

  Widget _results(BuildContext context, List<Studio> studios) {
    final colors = context.colors;
    final results = _filter.apply(studios, widget.query);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SearchHeader(
              SearchField(
                text: widget.query,
                onTap: () => context.push(const SearchPage()),
                onFilter: () => _openFilter(studios),
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.only(
                      top: AppSpace.sm,
                      bottom:
                          AppSpace.md + MediaQuery.paddingOf(context).bottom,
                    ),
                    sliver: SliverList.list(
                      children: [
                        HorizontalList(
                          gap: AppSpace.sm,
                          children: [
                            for (final category in studioCategories)
                              AppChip(
                                label: category,
                                selected: category == _filter.category,
                                onTap: () => setState(
                                  () => _filter = _filter.copyWith(
                                    category: category,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (results.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.screen,
                              vertical: AppSpace.sm,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${results.length} studio ditemukan',
                                    style: AppText.label.copyWith(
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => _openFilter(studios),
                                  child: SizedBox(
                                    height: 44,
                                    child: Row(
                                      spacing: AppSpace.xs,
                                      children: [
                                        Text(
                                          _filter.sort.label,
                                          style: AppText.label.copyWith(
                                            color: colors.textPrimary,
                                          ),
                                        ),
                                        AppIcon(
                                          'chevron_down_small',
                                          color: colors.textPrimary,
                                          size: 16,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (final studio in results)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpace.screen,
                                0,
                                AppSpace.screen,
                                AppSpace.md,
                              ),
                              child: StudioCard(studio: studio, detailed: true),
                            ),
                        ],
                      ],
                    ),
                  ),
                  if (results.isEmpty)
                    SliverEmpty(
                      EmptyState(
                        icon: 'search',
                        title: 'Studio nggak ketemu',
                        message:
                            'Belum ada studio yang cocok di ${widget.query}. '
                            'Coba ganti atau hapus filternya.',
                        action: 'Hapus Filter',
                        onAction: () =>
                            setState(() => _filter = const SearchFilter()),
                      ),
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

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    Widget block(double width, double height, double radius) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    return Semantics(
      label: 'Memuat daftar studio',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.xl,
        children: [
          Wrap(
            spacing: AppSpace.sm,
            children: [
              for (final width in const [72.0, 96.0, 80.0])
                block(width, 40, AppRadius.full),
            ],
          ),
          for (var i = 0; i < 5; i++)
            Row(
              spacing: AppSpace.md,
              children: [
                block(96, 96, AppRadius.field),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.sm,
                    children: [
                      block(double.infinity, 20, AppRadius.tag),
                      block(140, 16, AppRadius.tag),
                      block(90, 16, AppRadius.tag),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
