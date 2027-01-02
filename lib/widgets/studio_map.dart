import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../models/studio.dart';
import '../theme/app_theme.dart';

/// Peta OpenStreetMap dengan label harga di tiap studio. Studio yang titiknya
/// belum diisi tidak ikut tampil.
class StudioMap extends StatelessWidget {
  const StudioMap(
    this.studios, {
    super.key,
    this.selected,
    this.center,
    this.onSelected,
    this.position,
  });

  final List<Studio> studios;
  final Studio? selected;

  /// Titik tengah awal. Kosong berarti semua studio terlihat.
  final LatLng? center;

  /// Kosong berarti petanya cuma gambar, tidak bisa digeser.
  final ValueChanged<Studio>? onSelected;
  final LatLng? position;

  static const _jakarta = LatLng(-6.2, 106.816);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pins = [
      for (final studio in studios)
        if ((studio.lat, studio.lng) case (final lat?, final lng?))
          (studio, LatLng(lat, lng)),
    ];
    final points = [for (final pin in pins) pin.$2, ?position];
    return MediaQuery.withNoTextScaling(
      child: FlutterMap(
        options: MapOptions(
          initialCenter: center ?? points.firstOrNull ?? _jakarta,
          initialZoom: center == null && points.isEmpty ? 11 : 15,
          initialCameraFit: center == null && points.length > 1
              ? CameraFit.coordinates(
                  coordinates: points,
                  padding: const EdgeInsets.all(56),
                  maxZoom: 15,
                )
              : null,
          backgroundColor: colors.surface,
          interactionOptions: InteractionOptions(
            flags: onSelected == null
                ? InteractiveFlag.none
                : InteractiveFlag.all & ~InteractiveFlag.rotate,
          ),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.senadastudio',
          ),
          MarkerLayer(
            markers: [
              if (position case final at?)
                Marker(
                  point: at,
                  width: 28,
                  height: 28,
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.background, width: 6),
                    ),
                  ),
                ),
              for (final (studio, at) in pins)
                Marker(
                  point: at,
                  width: 82,
                  height: 40,
                  alignment: Alignment.topCenter,
                  child: Semantics(
                    button: onSelected != null,
                    selected: studio == selected,
                    label: '${studio.name}, ${studio.priceLabel} per jam',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: onSelected == null
                          ? null
                          : () => onSelected!(studio),
                      child: PricePin(
                        studio.shortPriceLabel,
                        selected: studio == selected,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SimpleAttributionLayer(
            builder: (_) => const Text('© OpenStreetMap'),
            backgroundColor: colors.background,
            foregroundColor: colors.textPrimary,
          ),
        ],
      ),
    );
  }
}

/// Peta kecil berbingkai yang membuka halaman peta.
class MapPreview extends StatelessWidget {
  const MapPreview(
    this.studios, {
    super.key,
    required this.label,
    required this.onTap,
  });

  final List<Studio> studios;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.card);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 220,
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: context.colors.border),
            borderRadius: radius,
          ),
          child: ClipRRect(
            borderRadius: radius,
            // Kamera awalnya dihitung sekali, jadi dibuat ulang kalau isinya
            // berubah.
            child: IgnorePointer(
              child: StudioMap(
                key: ValueKey(studios.map((s) => s.id).join()),
                studios,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Label harga dengan ujung runcing ke bawah.
class PricePin extends StatelessWidget {
  const PricePin(this.label, {super.key, this.selected = false});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final line = selected ? colors.accent : colors.textPrimary;
    return Column(
      children: [
        Container(
          width: 82,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.accent : colors.background,
            border: Border.all(color: line),
            borderRadius: BorderRadius.circular(AppRadius.pin),
          ),
          child: Text(
            label,
            style: AppText.caption.copyWith(
              color: selected ? colors.background : colors.textPrimary,
            ),
          ),
        ),
        CustomPaint(size: const Size(12, 6), painter: _PinTipPainter(line)),
      ],
    );
  }
}

class _PinTipPainter extends CustomPainter {
  const _PinTipPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..lineTo(size.width / 2, size.height)
        ..lineTo(size.width, 0)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_PinTipPainter old) => old.color != color;
}
