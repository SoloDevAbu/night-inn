import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design_strings.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_canvas.dart';
import 'package:night_inn/design/pixel_metrics.dart';

/// Shows how far along something is, from 0 to 1.
class PixelProgressBar extends StatelessWidget {
  const new({
    required this.value,
    required this.semanticLabel,
    super.key,
    this.color = NightPalette.good,
  });

  static const _rows = 8;

  /// Values outside 0 to 1 are drawn as empty or full.
  final double value;
  final String semanticLabel;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    final fraction = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return Semantics(
      container: true,
      label: semanticLabel,
      // Rounded down, so it never says 100% before it is done.
      value: DesignStrings.percent((fraction * 100 + 1e-9).floor()),
      child: CustomPaint(
        size: Size(double.infinity, _rows * unit),
        painter: _BarPainter(fraction: fraction, color: color, unit: unit),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  const new({required this.fraction, required this.color, required this.unit});

  static const _empty = PixelFrameColors(
    fill: NightPalette.panelShade,
    light: NightPalette.outline,
    shade: NightPalette.panelShade,
    outline: NightPalette.controlEdge,
  );

  final double fraction;
  final Color color;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final columns = (size.width / unit + 0.01).floor();
    final rows = (size.height / unit + 0.01).floor();
    final art = PixelCanvas(canvas, scale: unit)
      ..frame(0, 0, columns, rows, _empty);
    final room = columns - 4;
    if (room <= 0 || fraction == 0) return;
    // Any progress shows, and only finished progress looks finished.
    final filled = fraction == 1
        ? room
        : (room * fraction).floor().clamp(1, room > 1 ? room - 1 : 1);
    art
      ..rect(2, 2, filled, rows - 4, color)
      ..rect(2, 2, filled, 1, NightPalette.star);
  }

  @override
  bool shouldRepaint(_BarPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.color != color ||
      oldDelegate.unit != unit;
}
