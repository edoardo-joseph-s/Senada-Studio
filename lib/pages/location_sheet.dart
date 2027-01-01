import 'package:material_ui/material_ui.dart';

import '../data/sample_studios.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/menu_row.dart';
import '../widgets/overlays.dart';
import '../widgets/search_field.dart';

const _regions = {
  'Jakarta': [
    'Jakarta Barat',
    'Jakarta Pusat',
    'Jakarta Selatan',
    'Jakarta Timur',
    'Jakarta Utara',
  ],
  'Sekitar Jakarta': ['Tangerang', 'Depok', 'Bekasi'],
};

Future<void> showLocationSheet(BuildContext context) => showAppSheet<void>(
  context,
  title: 'Pilih Lokasi',
  largeTitle: true,
  child: const _LocationList(),
);

/// Minta izin lokasi.
/// shortcut: cuma dialog, belum membaca GPS atau membuka pengaturan ponsel.
/// Tambah plugin lokasi kalau jarak studio sudah dihitung dari koordinat.
Future<bool> askLocation(BuildContext context) async {
  final allowed = await showAppDialog(
    context,
    title: 'Izinkan akses lokasi?',
    message:
        'Dipakai cuma buat mengurutkan studio terdekat waktu aplikasi dibuka.',
    cancel: 'Nggak Dulu',
    confirm: 'Izinkan',
  );
  if (!allowed && context.mounted) {
    await showAppDialog(
      context,
      title: 'Lokasi belum diizinkan',
      message:
          'Jarak studio belum bisa dihitung. Nyalakan lokasi di pengaturan '
          'ponsel, atau pilih area sendiri.',
      confirm: 'Pilih Area',
    );
  }
  return allowed;
}

class _LocationList extends StatefulWidget {
  const _LocationList();

  @override
  State<_LocationList> createState() => _LocationListState();
}

class _LocationListState extends State<_LocationList> {
  String _query = '';

  void _select(String city) {
    context.app.selectCity(city);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        Column(
          spacing: AppSpace.xs,
          children: [
            SearchField(
              hint: 'Cari area atau kota',
              onChanged: (text) => setState(() => _query = text),
            ),
            MenuRow(
              icon: 'location',
              label: 'Pakai lokasi sekarang',
              showArrow: false,
              dense: true,
              onTap: () async {
                if (await askLocation(context) && mounted) {
                  _select('Jakarta Barat');
                }
              },
            ),
          ],
        ),
        for (final MapEntry(key: region, value: cities) in _regions.entries)
          _region(
            region,
            cities
                .where((c) => c.toLowerCase().contains(_query.toLowerCase()))
                .toList(),
          ),
      ],
    );
  }

  Widget _region(String region, List<String> cities) {
    if (cities.isEmpty) return const SizedBox.shrink();
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          region,
          style: AppText.caption.copyWith(color: colors.textSecondary),
        ),
        for (final (index, city) in cities.indexed) ...[
          if (index > 0) const Divider(),
          _city(city),
        ],
      ],
    );
  }

  Widget _city(String city) {
    final colors = context.colors;
    final available = SampleStudios.all.any((s) => s.city.contains(city));
    return Semantics(
      button: true,
      enabled: available,
      selected: context.app.city == city,
      child: InkWell(
        onTap: available ? () => _select(city) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  available ? city : '$city · belum ada studio',
                  style: AppText.body.copyWith(
                    color: available
                        ? colors.textPrimary
                        : colors.textSecondary,
                  ),
                ),
              ),
              if (context.app.city == city)
                AppIcon('check', color: colors.textPrimary),
            ],
          ),
        ),
      ),
    );
  }
}
