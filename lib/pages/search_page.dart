import 'package:material_ui/material_ui.dart';

import '../data/sample_studios.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/menu_row.dart';
import '../widgets/overlays.dart';
import '../widgets/search_field.dart';
import 'navigation.dart';
import 'search_results_page.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  void _search(BuildContext context, String text) {
    final query = text.trim();
    if (query.isEmpty) return;
    context.app.rememberSearch(query);
    final studio = [
      ...SampleStudios.all,
      SampleStudios.nadaKita,
    ].where((s) => s.name.toLowerCase() == query.toLowerCase()).toList();
    if (studio.length == 1) {
      context.openStudio(studio.single);
    } else {
      context.push(SearchResultsPage(query: query));
    }
  }

  @override
  Widget build(BuildContext context) {
    final recent = context.app.recentSearches;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SearchHeader(
              SearchField(
                autofocus: true,
                onSubmitted: (text) => _search(context, text),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screen,
                  AppSpace.lg,
                  AppSpace.screen,
                  AppSpace.xl,
                ),
                children: [
                  Text(
                    'Pencarian Terakhir',
                    style: AppText.subtitle.copyWith(
                      color: context.colors.textPrimary,
                    ),
                  ),
                  for (final query in recent)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.xs),
                      child: MenuRow(
                        icon: 'clock',
                        label: query,
                        onTap: () => _search(context, query),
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
