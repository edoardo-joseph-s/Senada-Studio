import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/sample_studios.dart';
import '../models/studio.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/map_preview.dart';
import '../widgets/overlays.dart';
import '../widgets/search_field.dart';
import '../widgets/studio_row.dart';
import 'location_sheet.dart';
import 'search_page.dart';

/// Ilustrasi peta dari design, bukan peta sungguhan.
class MapPage extends StatefulWidget {
  const MapPage({super.key, this.initial = SampleStudios.akustika});

  final Studio initial;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  static const _size = Size(390, 732);
  static const _places = [
    ('Tanjung Duren', Offset(108, 48)),
    ('Tomang', Offset(246, 48)),
    ('Grogol', Offset(324, 196)),
    ('Jl. S. Parman', Offset(238, 316)),
    ('Palmerah', Offset(300, 392)),
    ('Kemanggisan', Offset(92, 524)),
  ];
  static const _pins = [
    (SampleStudios.ruangNada, Offset(104, 136)),
    (SampleStudios.melodi, Offset(28, 276)),
    (SampleStudios.gema, Offset(138, 344)),
    (SampleStudios.akustika, Offset(92, 420)),
    (SampleStudios.irama, Offset(204, 484)),
  ];

  late Studio _selected = widget.initial;
  bool _showPosition = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRect(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: MediaQuery.withNoTextScaling(child: _map(context)),
                    ),
                  ),
                  Positioned(
                    left: AppSpace.screen,
                    right: AppSpace.screen,
                    bottom: AppSpace.xl + MediaQuery.paddingOf(context).bottom,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      spacing: AppSpace.xl,
                      children: [
                        AppIconButton(
                          'my_location',
                          label: 'Lokasi saya',
                          circled: true,
                          onPressed: () async {
                            final allowed = await askLocation(context);
                            if (mounted) {
                              setState(() => _showPosition = allowed);
                            }
                          },
                        ),
                        AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.lg,
                          ),
                          child: StudioRow(
                            _selected,
                            subtitle:
                                '${_selected.room} · ${_selected.distanceLabel}',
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

  Widget _map(BuildContext context) {
    final colors = context.colors;
    return SizedBox.fromSize(
      size: _size,
      child: Stack(
        children: [
          SvgPicture.asset(
            'assets/images/map/streets.svg',
            colorFilter: ColorFilter.mode(colors.border, BlendMode.srcIn),
            excludeFromSemantics: true,
          ),
          SvgPicture.asset(
            'assets/images/map/main_roads.svg',
            colorFilter: ColorFilter.mode(
              colors.textSecondary,
              BlendMode.srcIn,
            ),
            excludeFromSemantics: true,
          ),
          for (final (name, at) in _places)
            Positioned(
              left: at.dx,
              top: at.dy,
              child: Text(
                name,
                style: AppText.caption.copyWith(color: colors.textSecondary),
              ),
            ),
          if (_showPosition)
            Positioned(
              left: 176,
              top: 256,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: colors.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.background, width: 6),
                ),
              ),
            ),
          for (final (studio, at) in _pins)
            Positioned(
              left: at.dx,
              top: at.dy,
              child: Semantics(
                button: true,
                selected: studio == _selected,
                label: '${studio.name}, ${studio.priceLabel} per jam',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _selected = studio),
                  child: PricePin(
                    studio.shortPriceLabel,
                    selected: studio == _selected,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
