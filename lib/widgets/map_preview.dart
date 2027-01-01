import 'package:material_ui/material_ui.dart';

import '../data/sample_studios.dart';
import '../theme/app_theme.dart';

/// Ilustrasi peta di Home, bukan peta sungguhan. Ukuran aslinya 350x220 dan
/// diskalakan mengikuti lebar layar.
class MapPreview extends StatelessWidget {
  const MapPreview({super.key, required this.onTap});

  final VoidCallback onTap;

  static const _size = Size(350, 220);

  static const _places = [
    ('Tanjung Duren', Offset(20, 12)),
    ('Tomang', Offset(216, 12)),
    ('Grogol', Offset(246, 72)),
    ('Palmerah', Offset(282, 140)),
    ('Kemanggisan', Offset(102, 188)),
    ('Jl. S. Parman', Offset(214, 98)),
  ];

  static const _pins = [
    (SampleStudios.ruangNada, Offset(60, 36)),
    (SampleStudios.melodi, Offset(12, 82)),
    (SampleStudios.gema, Offset(118, 84)),
    (SampleStudios.akustika, Offset(66, 138)),
    (SampleStudios.irama, Offset(168, 140)),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return Semantics(
      button: true,
      label: 'Buka peta studio di sekitar',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: FittedBox(
          fit: BoxFit.fitWidth,
          child: MediaQuery.withNoTextScaling(
            child: Container(
              width: _size.width,
              height: _size.height,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              foregroundDecoration: BoxDecoration(
                border: Border.all(color: colors.border),
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: CustomPaint(
                painter: _RoadPainter(
                  street: colors.border,
                  mainRoad: colors.textSecondary.withValues(alpha: 0.5),
                ),
                child: Stack(
                  children: [
                    for (final (name, at) in _places)
                      Positioned(
                        left: at.dx,
                        top: at.dy,
                        child: Text(name, style: caption),
                      ),
                    Positioned(
                      left: 12,
                      top: 192,
                      child: Container(
                        width: 56,
                        height: 19,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(color: colors.textPrimary),
                            right: BorderSide(color: colors.textPrimary),
                            bottom: BorderSide(color: colors.textPrimary),
                          ),
                        ),
                        child: Text(
                          '500 m',
                          style: caption.copyWith(color: colors.textPrimary),
                        ),
                      ),
                    ),
                    for (final (studio, at) in _pins)
                      Positioned(
                        left: at.dx,
                        top: at.dy,
                        child: PricePin(studio.shortPriceLabel),
                      ),
                  ],
                ),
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

class _RoadPainter extends CustomPainter {
  const _RoadPainter({required this.street, required this.mainRoad});

  final Color street;
  final Color mainRoad;

  static const _streets = [
    [Offset(0, 42), Offset(62, 34), Offset(120, 38), Offset(186, 26)],
    [Offset(40, 0), Offset(52, 92), Offset(46, 138)],
    [Offset(126, 0), Offset(118, 84), Offset(132, 126)],
    [Offset(0, 90), Offset(52, 92), Offset(118, 84)],
    [Offset(70, 137), Offset(76, 220)],
    [Offset(0, 178), Offset(76, 176), Offset(150, 180), Offset(222, 172)],
    [Offset(150, 126), Offset(150, 220)],
    [Offset(186, 62), Offset(252, 54), Offset(350, 60)],
    [Offset(252, 0), Offset(252, 54), Offset(262, 128), Offset(250, 220)],
    [Offset(207, 112), Offset(262, 128), Offset(350, 118)],
    [Offset(222, 172), Offset(350, 164)],
    [Offset(300, 60), Offset(306, 220)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromLTRBR(262, 186, 332, 212, const Radius.circular(4)),
      Paint()..color = street,
    );

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final streets = Path();
    for (final points in _streets) {
      streets.addPolygon(points, false);
    }
    canvas.drawPath(
      streets,
      line
        ..color = street
        ..strokeWidth = 3,
    );

    line
      ..color = mainRoad
      ..strokeWidth = 5;
    canvas.drawPath(
      Path()
        ..moveTo(0, 142)
        ..cubicTo(60, 140, 110, 130, 160, 126)
        ..cubicTo(185, 123, 192, 112, 204, 108),
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(195, 0)
        ..cubicTo(195, 40, 172, 58, 178, 80)
        ..cubicTo(184, 98, 205, 98, 207, 125)
        ..cubicTo(209, 165, 225, 195, 240, 220),
      line,
    );
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.street != street || old.mainRoad != mainRoad;
}
