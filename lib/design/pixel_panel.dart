import 'package:flutter/widgets.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_canvas.dart';
import 'package:night_inn/design/pixel_metrics.dart';
import 'package:night_inn/design/pixel_text.dart';

/// Paints [colors] as a box behind its child.
class PixelFramePainter extends CustomPainter {
  const new({
    required this.unit,
    required this.colors,
    this.top = 0,
    this.lip = 0,
  });

  final double unit;
  final PixelFrameColors colors;

  /// Art pixels left empty above the box, used to push a button down.
  final int top;
  final int lip;

  @override
  void paint(Canvas canvas, Size size) {
    // The small allowance keeps 48.0 / 1.6 from losing a pixel to rounding.
    final columns = (size.width / unit + 0.01).floor();
    final rows = (size.height / unit + 0.01).floor();
    PixelCanvas(
      canvas,
      scale: unit,
    ).frame(0, top, columns, rows - top, colors, lip: lip);
  }

  @override
  bool shouldRepaint(PixelFramePainter oldDelegate) =>
      oldDelegate.unit != unit ||
      oldDelegate.colors != colors ||
      oldDelegate.top != top ||
      oldDelegate.lip != lip;
}

/// A framed box that groups content, with an optional heading.
class PixelPanel extends StatelessWidget {
  const new({
    required this.child,
    super.key,
    this.title,
    this.padding = const EdgeInsets.all(PixelMetrics.gap),
  });

  static const colors = PixelFrameColors(
    fill: NightPalette.panel,
    light: NightPalette.panelLight,
    shade: NightPalette.panelShade,
    outline: NightPalette.outline,
  );

  final Widget child;
  final String? title;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return CustomPaint(
      painter: PixelFramePainter(
        unit: PixelMetrics.unitOf(context),
        colors: colors,
      ),
      child: Padding(
        padding: padding,
        child: title == null
            ? child
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    // Or the screen reader takes all that follows for a part
                    // of the heading.
                    container: true,
                    header: true,
                    child: PixelText(title, style: PixelTextStyle.title),
                  ),
                  const SizedBox(height: PixelMetrics.gapSmall),
                  // Or its text joins the node around the heading, and is read
                  // before it.
                  Semantics(container: true, child: child),
                ],
              ),
      ),
    );
  }
}
