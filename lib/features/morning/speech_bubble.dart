import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';

/// Somebody on the left who says [child].
class SpeechBubble extends StatelessWidget {
  const new({required this.portrait, required this.child, super.key});

  /// The color of the words, which are on a light ground.
  static const Color ink = NightPalette.outline;

  static const colors = PixelFrameColors(
    fill: NightPalette.star,
    light: NightPalette.star,
    shade: NightPalette.textMuted,
    outline: NightPalette.outline,
  );

  /// The one who speaks. Null while the picture loads.
  final Widget? portrait;
  final Widget child;

  /// The size of every guest's picture, in art pixels.
  static const _portraitWidth = 24;
  static const _portraitHeight = 32;

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _portraitWidth * unit,
          height: _portraitHeight * unit,
          child: portrait,
        ),
        Expanded(
          child: CustomPaint(
            painter: _BubblePainter(unit),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                _BubblePainter.tail.first.length * unit + PixelMetrics.gapSmall,
                PixelMetrics.gapSmall,
                PixelMetrics.gapSmall,
                PixelMetrics.gapSmall + unit,
              ),
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}

class _BubblePainter extends CustomPainter {
  const new(this.unit);

  /// Points at the face. Its last column covers the outline of the box.
  static const tail = [
    '.....#',
    '...##o',
    '.##ooo',
    '#ooooo',
    '.##ooo',
    '...##o',
    '.....#',
  ];
  static const _tailTop = 7;

  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    // The small allowance keeps rounding from losing a pixel.
    final columns = (size.width / unit + 0.01).floor();
    final rows = (size.height / unit + 0.01).floor();
    final left = tail.first.length - 1;
    PixelCanvas(canvas, scale: unit)
      ..frame(left, 0, columns - left, rows, SpeechBubble.colors)
      ..sprite(0, _tailTop, tail, {
        '#': SpeechBubble.colors.outline,
        'o': SpeechBubble.colors.fill,
      });
  }

  @override
  bool shouldRepaint(_BubblePainter oldDelegate) => oldDelegate.unit != unit;
}
