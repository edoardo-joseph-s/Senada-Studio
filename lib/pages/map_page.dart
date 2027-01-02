import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/studio.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/overlays.dart';
import '../widgets/search_field.dart';
import '../widgets/studio_map.dart';
import '../widgets/studio_row.dart';
import 'location_sheet.dart';
import 'search_page.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key, this.initial});

  /// Studio yang langsung terpilih.
  final Studio? initial;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  late Studio? _selected = widget.initial;
  bool _onMe = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final app = context.app;
    final studios = app.studios;
    // Yang sedang tutup tidak ada di daftar, jadi diambil sendiri.
    Studio? find(Studio? studio) => studio == null
        ? null
        : studios?.where((s) => s == studio).firstOrNull ?? app.studio(studio);
    final initial = find(widget.initial);
    final selected = find(_selected);
    final center = _onMe
        ? app.position
        : switch ((initial?.lat, initial?.lng)) {
            (final lat?, final lng?) => LatLng(lat, lng),
            _ => null,
          };
    final loading =
        studios == null || widget.initial != null && initial == null;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            SearchHeader(
              SearchField(onTap: () => context.push(const SearchPage())),
            ),
            const Divider(),
            Expanded(
              child: loading
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpace.screen),
                      child: Center(
                        child: LoadState(
                          app.studiosError ??
                              (widget.initial == null
                                  ? null
                                  : app.studioError(widget.initial!)),
                          onRetry: app.touch,
                        ),
                      ),
                    )
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        StudioMap(
                          key: ValueKey(center),
                          {...studios, ?initial}.toList(),
                          center: center,
                          selected: selected,
                          position: app.position,
                          onSelected: (studio) =>
                              setState(() => _selected = studio),
                        ),
                        Positioned(
                          left: AppSpace.screen,
                          right: AppSpace.screen,
                          bottom:
                              AppSpace.xl +
                              MediaQuery.paddingOf(context).bottom,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            spacing: AppSpace.xl,
                            children: [
                              AppIconButton(
                                'my_location',
                                label: 'Lokasi saya',
                                circled: true,
                                onPressed: () async {
                                  final found = await askLocation(context);
                                  if (found && mounted) {
                                    setState(() => _onMe = true);
                                  }
                                },
                              ),
                              if (selected != null)
                                AppCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpace.lg,
                                  ),
                                  child: StudioRow(
                                    selected,
                                    subtitle: [
                                      selected.room,
                                      ?selected.distanceLabel,
                                    ].join(' · '),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      backgroundColor: colors.background,
    );
  }
}
