import 'package:material_ui/material_ui.dart';

import '../models/search_filter.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_chip.dart';
import '../widgets/app_page.dart';
import '../widgets/overlays.dart';

/// Mengembalikan filter baru, atau `null` kalau lembarnya ditutup.
Future<SearchFilter?> showFilterSheet(
  BuildContext context,
  SearchFilter initial, {
  required int Function(SearchFilter) count,
}) async {
  final filter = ValueNotifier(initial);
  final result = await showAppSheet<SearchFilter>(
    context,
    title: 'Filter',
    largeTitle: true,
    child: ValueListenableBuilder(
      valueListenable: filter,
      builder: (context, value, _) =>
          _FilterOptions(value, onChanged: (next) => filter.value = next),
    ),
    bottom: ValueListenableBuilder(
      valueListenable: filter,
      builder: (context, value, _) => ButtonPair(
        AppButton.outline(
          'Reset',
          onPressed: () => filter.value = const SearchFilter(),
        ),
        AppButton(
          'Tampilkan ${count(value)} Studio',
          padding: AppSpace.sm,
          onPressed: () => Navigator.pop(context, value),
        ),
      ),
    ),
  );
  return result;
}

class _FilterOptions extends StatelessWidget {
  const _FilterOptions(this.filter, {required this.onChanged});

  final SearchFilter filter;
  final ValueChanged<SearchFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.screen,
      children: [
        _group(context, 'Urutkan', [
          for (final sort in StudioSort.values)
            AppChip(
              label: sort.label,
              selected: sort == filter.sort,
              onTap: () => onChanged(filter.copyWith(sort: sort)),
            ),
        ]),
        _group(context, 'Kategori', [
          for (final category in [
            allCategories,
            ...context.app.choices('kategori'),
          ])
            AppChip(
              label: category,
              selected: category == filter.category,
              onTap: () => onChanged(filter.copyWith(category: category)),
            ),
        ]),
        _group(context, 'Harga per jam', [
          for (final price in PriceRange.values)
            AppChip(
              label: price.label,
              selected: price == filter.price,
              onTap: () => onChanged(
                filter.copyWith(
                  price: () => price == filter.price ? null : price,
                ),
              ),
            ),
        ]),
        _group(context, 'Kapasitas', [
          for (final capacity in CapacityRange.values)
            AppChip(
              label: capacity.label,
              selected: capacity == filter.capacity,
              onTap: () => onChanged(
                filter.copyWith(
                  capacity: () => capacity == filter.capacity ? null : capacity,
                ),
              ),
            ),
        ]),
        _group(context, 'Fasilitas', [
          for (final facility in context.app.choices('fasilitas'))
            AppChip(
              label: facility,
              selected: filter.facilities.contains(facility),
              onTap: () => onChanged(
                filter.copyWith(
                  facilities: filter.facilities.contains(facility)
                      ? filter.facilities.difference({facility})
                      : {...filter.facilities, facility},
                ),
              ),
            ),
        ]),
      ],
    );
  }

  Widget _group(BuildContext context, String title, List<Widget> chips) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.sm,
      children: [
        Text(
          title,
          style: AppText.label.copyWith(color: context.colors.textPrimary),
        ),
        Wrap(spacing: AppSpace.sm, runSpacing: AppSpace.sm, children: chips),
      ],
    );
  }
}
