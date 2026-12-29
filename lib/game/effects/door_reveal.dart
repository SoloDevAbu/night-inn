import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';

/// Shows [child] behind two doors that slide apart from the middle, one art
/// pixel at a time. Backwards they close again.
class DoorReveal extends StatelessWidget {
  const new({required this.animation, required this.child, super.key});

  static const duration = Duration(milliseconds: 260);

  /// From closed (0) to open (1).
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    return CustomPaint(
      foregroundPainter: _DoorEdges(animation, unit),
      child: ClipRect(clipper: _DoorGap(animation, unit), child: child),
    );
  }
}

/// The part of [size] that the doors leave open.
Rect _gapOf(Size size, double open, double unit) {
  if (open >= 1) return Offset.zero & size;
  final columns = size.width / 2 / unit;
  final half = (Curves.easeOut.transform(open) * columns).floor() * unit;
  // On a whole art pixel, or the edges would blur.
  final middle = columns.floor() * unit;
  return Rect.fromLTRB(middle - half, 0, middle + half, size.height);
}

class _DoorGap extends CustomClipper<Rect> {
  new(this._animation, this._unit) : super(reclip: _animation);

  final Animation<double> _animation;
  final double _unit;

  @override
  Rect getClip(Size size) => _gapOf(size, _animation.value, _unit);

  @override
  bool shouldReclip(_DoorGap oldClipper) =>
      oldClipper._animation != _animation || oldClipper._unit != _unit;
}

class _DoorEdges extends CustomPainter {
  new(this._animation, this._unit) : super(repaint: _animation);

  final Animation<double> _animation;
  final double _unit;

  @override
  void paint(Canvas canvas, Size size) {
    final open = _animation.value;
    if (open <= 0 || open >= 1) return;
    final gap = _gapOf(size, open, _unit);
    final paint = Paint()..isAntiAlias = false;
    // Dark wood with a line of light from the room behind it.
    for (final (color, width) in [
      (NightPalette.wood, 3),
      (NightPalette.lampDim, 1),
    ]) {
      paint.color = color;
      canvas
        ..drawRect(
          Rect.fromLTWH(
            gap.left - (width - 1) * _unit,
            0,
            width * _unit,
            size.height,
          ),
          paint,
        )
        ..drawRect(
          Rect.fromLTWH(gap.right - _unit, 0, width * _unit, size.height),
          paint,
        );
    }
  }

  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_DoorEdges oldDelegate) =>
      oldDelegate._animation != _animation || oldDelegate._unit != _unit;
}
