import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/menu_row.dart';
import '../widgets/overlays.dart';
import '../widgets/search_field.dart';

Future<void> showLocationSheet(BuildContext context) => showAppSheet<void>(
  context,
  title: 'Pilih Lokasi',
  largeTitle: true,
  child: const _LocationList(),
);

/// Membaca posisi ponsel ke [AppState.position]. `false` kalau tidak diizinkan
/// atau belum ketemu.
Future<bool> askLocation(BuildContext context) async {
  final app = context.app;
  bool granted(LocationPermission permission) =>
      permission == LocationPermission.always ||
      permission == LocationPermission.whileInUse;
  var permission = await Geolocator.checkPermission();
  if (!context.mounted) return false;
  if (permission == LocationPermission.denied) {
    final allowed = await showAppDialog(
      context,
      title: 'Izinkan akses lokasi?',
      message:
          'Dipakai cuma buat mengurutkan studio terdekat waktu aplikasi '
          'dibuka.',
      cancel: 'Nggak Dulu',
      confirm: 'Izinkan',
    );
    if (allowed) permission = await Geolocator.requestPermission();
  }
  if (granted(permission)) {
    try {
      final at = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 15),
        ),
      );
      app.setPosition(LatLng(at.latitude, at.longitude));
      return true;
    } on Exception {
      if (context.mounted) {
        context.toast('Lokasi belum ketemu. Nyalakan GPS, ya', icon: 'info');
      }
      return false;
    }
  }
  if (context.mounted) {
    await showAppDialog(
      context,
      title: 'Lokasi belum diizinkan',
      message:
          'Jarak studio belum bisa dihitung. Nyalakan lokasi di pengaturan '
          'ponsel, atau pilih area sendiri.',
      confirm: 'Pilih Area',
    );
  }
  return false;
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

  Future<void> _useCurrent() async {
    if (!await askLocation(context) || !mounted) return;
    final nearest = context.app.nearestCity;
    nearest == null
        ? context.toast('Belum ada studio di dekatmu', icon: 'info')
        : _select(nearest);
  }

  @override
  Widget build(BuildContext context) {
    final cities = context.app
        .choices('area')
        .where((c) => c.toLowerCase().contains(_query.toLowerCase()));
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
              onTap: _useCurrent,
            ),
          ],
        ),
        for (final (region, cities) in [
          ('Jakarta', cities.where((c) => c.startsWith('Jakarta'))),
          ('Kota Lain', cities.where((c) => !c.startsWith('Jakarta'))),
        ])
          _region(region, cities.toList()),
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
    final available = (context.app.studios ?? const []).any(
      (s) => s.city == city,
    );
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
